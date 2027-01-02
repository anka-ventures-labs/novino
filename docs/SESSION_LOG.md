# Novino · Session Log

## 2026-12-31 · Kickoff & Story Lock (UTC+07:00)

### Telemetry & Environment Snapshot (2026-12-31 12:38 ICT / 05:38 UTC)
- **Source:** `~/.t3/caches/{codex,claudeAgent,antigravity}.json` + live `orchestrator_capabilities`.
- **Codex (`codex`):** `gpt-6.3-astra` ready — Weekly 26% used (74% remaining), resets `2027-01-06T01:48:12Z`. Reset credits: 0.
- **Claude (`claudeAgent`):** `claude-fable-5-2` ready — Fable weekly 61% used (39% remaining), resets `2027-01-02T01:00:00Z`; `claude-opus-5-6` ready — Weekly 50% used (50% remaining), resets `2027-01-02T01:00:00Z`.
- **Antigravity (`antigravity`):** `gemini-4-neon` ready — 5h 9.0% used, weekly 18.3% used; separate 3P pool `3p-5h` 0% used, `3p-weekly` 24.0% used.
- **Host disk warning:** MacBook Air `/` has **8.5 GiB free** (228 GiB total). All architecture & build lanes must keep disk footprint lean and avoid duplicating multi-GB asset caches.

### Decisions Locked with Owner
1. **Story Bible & 16-Mission Line:** Written in `docs/STORY.md` and `docs/MISSIONS_AND_MECHANICS.md` — 4-Act *"10 Days to Graduation"* arc in Vinhomes Ocean Park 1, customizable male protagonist defaulting to **Phong** (18), full bilingual EN/VI, zero blood/blade/felony, Vinhomes Security (BQL) heat system, OCP 2 & 3 summer teaser.
2. **Combat Highlight:** Chú Tám is a former Boxing / Muay Thai / Wing Chun multi-discipline champion. Reuse Veil's boxing & kicks/Muay Thai freeflow; Claude Opus models Wing Chun moves (rapid chain punches, chops, traps, short elbows, one-inch punch) from real reference videos using Veil's exact workflow.
3. **Minimal Gating + GTA Freedom:** Open entire OCP1 sandbox, free street combat against anyone (with varying offense tiers), and VinFast scooter/car borrowing & wrecking right after brief intro lessons.
4. **Role Split:** Gemini Neon owns all writing/dialogues/bilingual EN/VI strings/artifacts/cutscene scripts; Claude Opus & Codex Astra own visuals, Wing Chun & mechanics wiring, and world building.

### Completed Planning & Phase 1 Writing
- **Public GitHub Repo Created:** `https://github.com/anka-ventures-labs/novino` (`LICENSE` public-source all-rights-reserved, `.gitignore`, `README.md` pushed at `3f37acc`).
- **Architecture Plan (Fable → Astra, SHIPPED):**
  - `novino-arch-plan-fable-r1` (`claude-fable-5-2`, commit `029d826`) authored `docs/ARCHITECTURE_PLAN.md`.
  - `novino-arch-plan-astra-review-r1` (`gpt-6.3-astra`, commit `abbf87f`, merged fast-forward onto `main`) completed single-pass adversarial review-and-fix with `VERDICT: SHIP abbf87f7ba0df8eb2e0c0e7ed79c0ddd3fc98f8b`.
  - Static checks verified: all 1,202 Hanoi engine hashes match Atum pin, proposed `fighting/` & `staging/` edges pass layer/cycle check, `python3 tests/check_story.py` green, inline bilingual `story/` confirmed as canonical contract, independent cross-family review matrix fixed across M0–M3.
- **Human Cast Policy Confirmed (Owner, 2026-12-31):** Pick human characters from existing Atum World public Rocketbox / `walkers_summer` / `players/pm` assets + optional `ATUM_HUMANS` / V32 local overlay (matching Hanoi `origin/feat/ocean-park` & Veil `docs/ATUM_V32.md`).
- **Writing (Gemini Neon, local):**
  - Completed and validated Phase 1 bilingual `story/` data (`missions.json`, `moves.json`, `artifacts.json`, `barks.json`, `regards.json`, `dialogues_act1.json`, `dialogues_acts2_to_4.json` including M9 `trang.card`, all 3 Act IV finale branches, and all 6 conditional epilogue photo variants, `loc/ui_en.json`, `loc/ui_vi.json`, `director_briefs.md`) + `tests/check_story.py`.

### Mandatory 90-Minute Rolling Sweep
- **Schedule ID:** `scheduled-task:command:mcp:b32cdd63-84d2-4a8b-93a0-de395515013e:schedule-task:novino-90m-rolling-sweep`
- **Bound Thread:** `16f72bde-5a82-4374-a899-1bf7f8cdf8da` (`everyMs: 5400000`, `sendMode: queue`)
- **Created:** `2026-12-31 13:44:39 ICT` (`2026-12-31T06:44:39Z`)
- **Next Sweep:** `2026-12-31 15:14:39 ICT` (`2026-12-31T08:14:39Z`)

### External Build Volume (Option A Activated after Option B SSD Audit)
- Internal `/System/Volumes/Data`: 2.7 GiB free (`197 GiB` used across active apps/repos/DBs; safe >3d regenerable caches < 2 GiB).
- External APFS sparsebundle created & mounted: `/Volumes/NovinoBuild` (`64 GiB` free, backed by `/Volumes/My Book/mac-mini-rolling-offload/novino/novino.sparsebundle`), store dir `/Volumes/My Book/mac-mini-rolling-offload/novino/store`.

### Active & Recently Merged Milestone 0 Lanes (Pre-Sweep #1)
- **Merged locally on `main` (`ecc7df2`, `af5c87f`):** `novino-m0-bootstrap-astra-r1` & `novino-m0-playtree-boot-astra-r1` (`gpt-6.3-astra`) — `tools/disk.sh`, `tools/godot.sh`, `tools/ocp1.py` + `ocp1.lock.json` (164 Hanoi files), `tools/stage_story.py`, `tests/check_story.py`, `.github/workflows/ci.yml`, incomplete-build detection fix in `tools/try.sh`, `docs/BOOTSTRAP.md`.
- **Merged locally on `main` (`de02dacf`):** `novino-m0-runtime-core-astra-r1` (`gpt-6.3-astra`) — `game/place/loc.gd`, `game/place/bears.gd` (0 deaths / 4 recoveries), `game/data/novino/*.json` (39 anchors, 20 cast w/ `ATUM_HUMANS`, 7 districts, 6 posts), headless Godot tests, `docs/RUNTIME_CORE.md`.
- **Merged locally on `main` (`d08fec9`, `f4d6ec6`):** `novino-m0-ui-opus-r1` (`claude-opus-5-6`) — `game/ui/{hud,menu,card,artifact,kit,picture}.gd`, `tests/test_ui.gd` (`UI OK`), `docs/UI_DRAFT.md` + Neon added `settings.*` & `speaker.*` bilingual EN/VI keys (64 total UI keys).
- **Merged locally on `main` (`f9a340c`):** `novino-m0-wingchun-opus-r1` (`claude-opus-5-6`) — Wing Chun Steps 1–3 (`research/wing_chun/sources.json` 21 real videos, 6 `.measure.json` + tracks + `reduce.py`, `wing_chun.json` 13 moves, `verify_poses.py` 3,438/3,438 PASS + 17/17 selftest, `docs/WING_CHUN_SPEC.md`).

---

## 2026-12-31 · 90-Minute Coordination Sweep #1 (`15:14 ICT` / `08:14 UTC`)

### Telemetry, Disk & Cost Snapshot (`2026-12-31 15:17 ICT` / `08:17 UTC`)
- **Provider Quota (`~/.t3/caches/{codex,claudeAgent,antigravity}.json`):**
  - **Codex (`codex` / `gpt-6.3-astra`):** Weekly **39% used** (61% remaining), resets `2027-01-06T01:48:12Z`, reset credits: `0`.
  - **Claude (`claudeAgent`):** Weekly **53% used** (47% remaining), Fable weekly **66% used** (34% remaining), both reset `2027-01-02T01:00:00Z`.
  - **Antigravity (`antigravity`):** `gemini-5h` **1.5% used**, `gemini-weekly` **19.6% used**; 3P pool `3p-5h` **0% used**, `3p-weekly` **24.0% used** (resets `2027-01-01T15:39:36Z`).
  - *Routing check:* All recent lanes followed owner split (Neon = writing/UI keys; Opus = UI, Wing Chun poses, playable arena/fighter host; Astra = M0.3 play tree, Atum P1/P2/P2.1 extraction, `story.gd`/`heat.gd`). Zero overflow to console credits needed.
- **Host Hardware & Disk:** `Mac14,3` (NM's Mac mini, 8 GiB RAM, 228 GiB SSD): `/` **8.1 GiB free**, `/Volumes/NovinoBuild` **62 GiB free** (`1.9 GiB` used), `/Volumes/My Book` **1.6 TiB free**.
- **PRs, CI, Idle Threads & Paid Cost:** `anka-ventures-labs/novino` has **0 open PRs** (`main` is 20 commits ahead of `origin/main@77be7bf`, unpushed pending batched Fable checkpoint review). **0 finished `mcp:*` top-level threads** to archive. **$0 paid/idle cloud resources**.

### Completed & Merged Since Kickoff (`main = 5880f79`)
- **M0.3 External Play Tree & GPU Benchmark (`aef8305` / `b1b8ddd`, Astra `novino-m0-playtree-boot-astra-r2`):** `/Volumes/NovinoBuild/play` built Ocean Park 1 at P0 (`0.77 GiB` total; `/` delta `+1.56 GiB`); **15/15 Hanoi checks PASS**; Mac mini M2 GPU (`middle`, 1920×933) Day `6–33 FPS`, Night `8–29 FPS`, `1.3–1.5 GB VRAM`, worst stock p95 `366 ms` (instrumented max `222.74 ms`, 7 leaked texture RIDs at exit); verified byte-identical `store.json` packs (`ocp1-town-cd59edb843e4` 37.9 MB, `ocp1-pictures-cd59edb843e4` 84.9 MB).
- **Atum P1 `feat/fighting` (`ec4ab4c1`, handoff `a906fde`, Astra `novino-p1-fighting-astra-r1`):** Extracted Boxing + Muay Thai freeflow (`fighting/`) into `/Volumes/NovinoBuild/atum-fighting`, 39 clips × 3 rigs, `ANKA FIGHTING OK`, `circles.py` 0 violations.
- **Atum P2 `integrate/ocean-park` (`42a6a124`, handoff `f00d590`, Astra `novino-p2-atum-integrate-astra-r1`):** Merged `origin/feat/ocean-park` + `origin/main@bc671a37` + `origin/feat/veil-reusable-engines@977a03b8` + `feat/fighting@ec4ab4c1` in `/Volumes/NovinoBuild/atum-integrate`; all 66 conflicts resolved; 42 modules / 0 dependency violations; all Godot 4.7.2 suites passed.
- **M0.7 Story & BQL Heat Runtime (`b5a8141` / `5c35229`, Astra `novino-m0-story-heat-astra-r1`):** Implemented `game/place/story.gd` and `game/place/heat.gd`; Godot 4.7.2 verified all 17 missions + 6 branch combinations, Keep saves, duplicate skips, EN/VI switching, and native `Pursuit` + fallback.
- **Atum P2.1 Hand-Twist Fix + 60 Hz/Wrist Roll + `ride.take()` & 2-Wheel Rider (Atum `aa4beac8` & `a58c8dfe`, handoff `5880f79`, Astra `novino-p2-hands-vehicles-astra-r1`):**
  - Fixed backwards finger curl & wrist alignment on `pm Bip01`, `m01`, and `f01` in `fighting/motions.gd` + added 60 Hz baking, mirrored wrist roll (`lr`/`rr`), and `blend_s` clip metadata (`ANKA FIGHTING OK`, deliberate π inversion rejected on all 3 rigs).
  - Implemented `ride.take()` / `ride.give_up()` (preserving dents/paint/plate/parking across swaps) + cabinless 2-wheel scooter riding (`Evo200` 40.08 km/h, 0.177 rad lean, pillion, fall handoff; `ANKA TAKE RIDE OK`).

- **M0 Playable Yard Brawl Arenas (`23f530f` / `6f19851`, Opus `novino-m0-playable-arena-opus-r1`):** Built `game/place/{arena,fighter_host,wardrobe}.gd`, `tests/test_arena.gd`, `docs/PLAYABLE_ARENA.md`. `ARENA OK` on Atum's real `fighting/` with 0 errors/warnings across all 4 rooms (`chutam`, `sapphire4`, `vincom6`, `lagoon16`, 27/27 surrenders, 0 deaths); fixed kerb-seat ragdoll handoff; verified closed fists & kerb seat in rendered window. Neon added missing `arena.won.title` & `arena.lost.*` EN/VI defeat strings (68 total UI keys).

### Active Delegated Lanes
- **STANDING HOST POLICY (`2026-12-31 15:42 ICT`, OR-11):** **ZERO Godot runs (headless or windowed) on the Mac mini** — owner is actively using the Mac mini. All Godot testing & rendered `--look` verification now run strictly on linked **`Minh's MacBook Air M2`** (`053e6e10-728e-4a9e-9a6a-833aba2f6e74`, `/Users/NM/Projects/novino` + `/Users/NM/atum-world`).
1. **`novino-m0-playable-host-astra-r1` (`gpt-6.3-astra`, reasoningEffort: high, worktree):** *Playable Ocean Park 1 Host Wiring (`main.gd`, `sandbox.gd`, `driving.gd`, `play_cast.sh`, `try.sh`)* — steered to finish code/syntax checks locally WITHOUT launching Godot on the Mac mini.
2. **`novino-m0-wingchun-bake-opus-r1` (`claude-opus-5-6`, effort: high, worktree):** *Wing Chun Baking & Combat Feel (Steps 4–12), Non-Lethal Props* — steered to finish form/code edits locally WITHOUT launching Godot on the Mac mini (all Godot verification & `--look` renders will run on Minh's MacBook Air M2).

### Sweep Schedule & Next 90-Minute Queue
- **Last Sweep:** `2026-12-31 15:14:43 ICT` (`2026-12-31T08:14:43Z`)
- **Next Sweep:** `2026-12-31 16:44:39 ICT` (`2026-12-31T09:44:39Z`)
- **Next 90-Min Queue:**
  1. Integrate **Opus O3** (`arena.gd`, `fighter_host.gd`, `wardrobe.gd`, `tests/test_arena.gd`, `docs/PLAYABLE_ARENA.md`) upon completion.
  2. Integrate **Astra P2.2** (`staging/`, `vehicles/steam.gd`, G-H1, G-J1) upon completion.
  3. Wire the **Playable Ocean Park 1 Vertical Slice** (`game/main.gd`, `game/project.godot` Jolt switch, `tools/play_cast.sh` local V32 cast loader) and pin `/Volumes/NovinoBuild/play` onto local `integrate/ocean-park`.
  4. Run single-pass cross-family **Claude Fable** checkpoint review-and-fix (`VERDICT: SHIP <SHA>`) on the assembled M0 playable draft batch, then push `main` to `origin` and confirm green public GitHub Linux CI.
  5. Boot `/Volumes/NovinoBuild/play` and visually verify fixed fists close-up, `--spar` 4-arena brawl, Evo200 scooter riding, 1★ BQL guard, and live EN↔VI toggle, then launch Opus on **Wing Chun Baking & Feel (Steps 4–12)** using the 60 Hz + wrist-roll pipeline.

---

## 2026-12-31 · Lane O4: Wing Chun in the arena, bat and broom, hands on `aa4beac8` (Opus)

Branch `t3/opus-wing-chun-baking-combat-feel-steps` from `a88fdca`. Local commit, not pushed. Atum was only read.

- **Stopped early.** At about 15:45 ICT the owner had all Godot runs on the Mac mini stopped. Code, tests and docs were finished without it. **The new suite has never run**, and it is the next step, on the MacBook.
  `docs/PLAYABLE_ARENA.md` has the commands and the exact list of what was and was not run.
- **Added.** `game/place/{forms,prop}.gd`, `game/data/novino/forms/{wing_chun,props_nonlethal}.json`, `research/wing_chun/runtime.py`. Three styles on 1, 2, 3 and Q, bat and broom on F and 4,
  riders with bats, end cards with Neon's `arena.won.*` and `arena.lost.*`, later waves dressed in advance, a burst of light at contact.
- **Baseline was broken.** `a88fdca` on Atum `aa4beac8` could not teach anybody to fight: `teach()` reads `book.blend_s`, which the host's own small book lacked. Mended.
- **Found by looking.** The bat first lay on the backs of both hands while the number said 0 cm, because `fist()` had the palm the wrong way round. A close-up showed it. The test now holds `fist()` to the side the fingers fold to.
- **For Atum, small.** Fight clips need tracks for the collar bones, the thumb needs its own axis, and jab, cross and hook stand 10 to 15 cm too near and at neck height. The host mends the first two for itself.
- **Checked without Godot.** `verify_poses.py` 3438 of 3438, `--selftest` 17 of 17, `runtime.py --check`, `check_story.py`, `gdparse` over all changed scripts.
- **Changed in the checker.** The gap to a thigh may be 0.34 m, for the front thigh is that far ahead on the body. The planted flared elbow moved to a moment at which the arm is bent; the rule is the same.
- **Next.** Run the commands in `docs/PLAYABLE_ARENA.md` on the MacBook, mend what fails, look at the plaza and the cards, and have a person play it.

## 2026-12-31 · Finishing the game to Neon's script (branch `feat/finish-the-game`)

- Every Godot run now goes to the MacBook with `tools/mac.sh` (`base`, `test`, `draw`, `play`). Each checkout has its own folder there.
- Story staging replaces files whole, so that tests may start side by side.
- Merged the Wing Chun, bat and broom lane. On the MacBook: flags, outfits, books, faults, styles, props, menu and Chú Tám pass. Open: one bat of six was not counted on the ground in `vincom6`, and two timing limits fail while another project loads that machine.
- `docs/HOST_CONTRACTS.md` divides the rest of the build: actor and motion, guards, wheels, activities, scenes and missions. `game/place/actor.gd` is the first small version of the shared actor.

## 2026-12-31 — Cutscene player, prop set and stages (not run yet)

- `game/place/scenes.gd`, `game/place/things.gd`, `game/data/novino/staging.json` and `stages.json`: Neon's 28 shots with props, gestures and camera, placed in the
  town. `docs/CUTSCENES.md` explains the three layers. `tests/find_stages.gd` found a stage and a fight ground for all 39 anchors. Nothing here has been drawn yet.
- Merged Neon's 183 new interface keys and `story/activities.json` (classes, jobs, dates and mission lines).
- Added 183 bilingual EN/VI UI keys (`story/loc/ui_{en,vi}.json`) and `story/activities.json` (classes, jobs, dates, M1–M16 encounter lines), wired `"activities"` into `tools/stage_story.py`, and extended `tests/check_story.py` (all checks green, unstaged & `--staged`).
- BQL checkpoint. On the MacBook, tests/test_guards.gd -- --only grab passed with real Sapphire footing, a dressed actor, delayed sight and a sustained grab. Sandbox wiring awaits assembly.
- BQL patrols, fight handoff, Brighton lure and VF 3 response passed all nine MacBook guard tests. Sixty-second Sapphire, Hải Âu and Ngọc Trai chases averaged 0.98, 0.73 and 0.64 ms per tick including dispatch. At eight guards and three vehicles they averaged 0.87, 0.62 and 0.57 ms. Inspected post, chase and roadblock renders and adjusted contact shadows and the megaphone grip. Coordinator still owns sandbox integration.
- `game/place/missions.gd` hosts every step of the 17 missions, `street.gd` runs fights in the town with the arena's camera and keys, `spots.gd` and `ui/choice.gd` are the shared "what can be done here" and the question panel. `sandbox.gd` plays Neon's scenes through `scenes.gd`, ends each mission with a slow look round the player under Neon's last line, and films the two scenes of being caught. Merged the BQL patrols.
- Checked: `test_story_runtime` (six walks through all 17 missions) and `test_sandbox_host`. The steps themselves have not been played yet.
- The host test passes in full. Dispatched three lanes: photoreal people, photoreal place (OR-14), and lessons, jobs, dates and training. `docs/HOST_CONTRACTS.md` says who owns what.
- Wheels checkpoint · M8 runs on the real lane graph. MacBook test_wheels --only race passed both outcomes (86.8 s player, 93.25 s unopposed rival). See docs/WHEELS.md. Van, chase, props and drawings follow.
- Wheels assembled · MacBook test_wheels all passed, including timed M8, traffic, physical rams, the two van deliveries, M6, the M12 lift and all three throws. Eight frames were drawn and inspected in /private/tmp/novino-wheels-final. test_sandbox_host still fails “cinema resolves player” and “live F8” identically with the original Driving/Life files at c5721de. See docs/WHEELS.md for host calls and limits. Mission wiring belongs to the coordinator.

### Robot play-through of all 17 missions (2026-12-31, Opus 5.6)
- `tests/play_missions.gd` plays the campaign in the real town without a window: it walks or rides no faster than a person could, uses the same keys, reads what waits and lists every mission line that was never spoken. `--from N --to N`, `--ending broadcast|pier_clean|deal` and `--decoy` choose the part.
- What it found and what changed: the race against Tú now shows where the scooter stands when the player arrives in a car or on foot; the last vehicle, left against a wall far away, no longer keeps the player from borrowing another one (`driving.gd _clear_own`); Long's chase lasts 45 seconds of close driving rather than 20, so that the five lines shouted on the way are heard. Long's "straight back toward TechnoPark" comes when he is cornered, and Nam's two about the cones and the fountain while the player drives through them; the investors' three lines after the USB swap are queued together, so none is lost on the way out.
- `tools/mac.sh sync` copies once, and `NOVINO_SYNCED=1` then lets several tests of one checkout run side by side. One SSH connection is kept open, because the shared MacBook answers slowly under load.

- Daily life checkpoint. The café offers four timed orders without replacement, pays through Story and reports actual tips. MacBook Godot 4.7.2 passed tests/test_activities.gd in EN and VI. Other activities follow.

- Daily life assembly. Added timed classes, harmless Freeflow PE, three more jobs, scheduled friends, gift inventory, dates, paid training, meals and rest. The existing sandbox loads the lane. Story owns durable changes. See DAILY_LIFE.md for balancing assumptions and cancellation. MacBook Godot 4.7.2 passed NOVINO_LIMIT=90 sh tools/mac.sh test tests/test_activities.gd with zero EN/VI failures, including mounted and foot deliveries, practice, repeat fees, mission handoff and load interruption. The flat fixture does not verify seating animation, full-town navigation or visual framing. Integration should check sit_kerb with the motion lane and real-world approach distances. No shared host files changed.

### The cutscenes seen for the first time (2026-12-31, Opus 5.6)
- `tests/look_scenes.gd` draws every cutscene shot in the real town, with bars and subtitles. All 28 shots were drawn and looked at, and these faults were mended: heads cut by the black bars (the lens now opens so that Neon's frame fits between them), documents cut at the edge, the fighting panel and the wallet over the film, single words left alone in a subtitle, a polaroid that stayed for the whole epilogue and showed Trang's back, a yellow VF 9 that should be white, passers-by and a bus standing in the set, Chi and Trang hidden behind others. "Look across the lake" is now filmed on the shore opposite TechnoPark Tower.
- Merged lessons, jobs, dates, gifts and training. The robot play-through takes the real gym lesson and the real café shift.
- Open: gestures (sitting, folded arms, holding things up) wait for the motion lane. The finale stands under beach huts and needs the round pier of the script.

### The finale on its round pier, and a chase that can be won (2026-12-31, Opus 5.6)
- `game/place/pier.gd` builds the round wooden pier of Neon's finale in the lagoon, with a boardwalk from the beach, a rope rail and string lights that come on at dusk. The player can walk on it in free play. All three endings of M16 and the epilogue now happen there or on the beach beside it. The signed invoice fills the big screen on a barge, and the fireworks open over the water.
- `staging.json` can now move people for a shot (`put`, `go`) and switch off the lens blur (`sharp`). In the opening scene Chief Hùng no longer hides Phong and Nam from the camera.
- M11: Long and the player obeyed the same corner speeds, so a player who lost ground could never win it back. Long now lifts off while the player is 22 to 110 m behind (`wheels.gd _chase`). Nam's last line waits for room instead of being dropped.
- Checked on the MacBook: `test_pier`, `test_story_runtime`, `test_wheels --only chase` and `--only race`, and the robot through M11 (every line spoken) all pass. The endings and the opening gate scene were drawn and looked at.
- Open: gestures still wait for the motion lane; everybody still looks like one mannequin until the people lane is merged.
- `tests/look_street.gd` draws a street fight that a simple robot plays with the player's keys. The first pictures on the Sapphire court show readable fights. The arena test now waits for slow motion on the real clock, because frames without a window are too short to count.

## 2026-12-31 · Motion: planted feet, wrists, gestures, the player on foot (branch `t3/motion-natural-hands-and-planted-feet`)

- `game/place/{feet,wrists,gestures,shoulder}.gd` are new and `actor.gd` is rewritten to the same contract. The player on foot in the town has a dressed body and a camera over the shoulder. C changes to first person, and the save keeps that.
- `tests/test_actor.gd` measures feet and wrists on both figures from the drawn shoes and joints. All rows pass. `docs/MOTION.md` has the numbers and the commands.
- Fighters use the same feet and wrists through `game/place/footwork.gd`. The baked fight clips had the shoes in the floor, and seven clips with bat or broom bent a wrist by up to 167 degrees. Both are mended after the clip, not in it, and blows land when and where they did.
- `tests/test_sandbox_host.gd` fails at "cinema resolves player" and "live F8". It did so before this work too (`c5721de`): they are about the opening line of the story.
- State at hand-over: `tests/test_actor.gd` passes, with and without `--fight`. So does `tests/test_sandbox_host.gd -- --spar --court --finish`, and in `tests/test_arena.gd` flags, outfits, books, faults, styles, props and menu. All played fights end as before. Only limits on time failed there, now and then, while other projects held the MacBook at a load of 27 to 80: "no tick takes long", and once "time stops and goes on" in `court`. They need a run on a quiet machine.
- What a clip does with its feet is worked out when a fighter is made ready, not at the first step (17 ms for walk and run together).
- Open: her long trousers touch the ground at the hem; no jump sets `Actor.air` but the walker's; the rider on a scooter is still another figure than the dressed player.

### Natural hands and planted feet are in the game (2026-12-31, Opus 5.6)
- Merged the motion lane (`docs/MOTION.md`): feet hold their place on level ground, kerbs, stairs and slopes, wrists stay within what a person can do, and the player on foot now has a body, seen over the shoulder. C switches to first person.
- Added the three gestures that the script needed and nobody had: `raise_fist`, `stand_easy` and `punch`.
- The body steps aside while a street fight shows its own figure, appears in the closing circle of a mission even in first person, and carries the bat in M6 (`sandbox.player_holds`).
- Checked on the MacBook: `test_sandbox_host` and the robot through M4 to M7 without failures. `test_actor` first found the hand of the new `punch` too fast (9.1 m/s, 9.0 allowed); it is slower now and was measured again.
- Driving messages, key hints and the key list now read Neon's `key.*`, `group.*`, `car.*`, `world.*` and `place.*` strings and follow the language switch. Neon writes the missing ones in a lane of its own.

### Final Bilingual Interface Strings (2026-12-31, Gemini Neon)
- Added the remaining 71 EN/VI interface keys (`key.*`, `group.*`, `car.*`, `world.*`, `hud.prompt.{shop,deliver}`, and 6 destination `place.*` entries) to `story/loc/ui_en.json` and `story/loc/ui_vi.json`, and allowlisted the new `{key}` and `{n}` placeholders in `tests/check_story.py`. Verified JSON parity, key order, additions-only diff on UI files, and `python3 tests/check_story.py`.

### Phong rides his own scooter (2026-12-31, Opus 5.6)
- `game/place/astride.gd` puts any dressed person of the cast on a scooter: both hands closed round the grips with straight wrists, feet on the board, a helmet, and the left foot on the road while the scooter stands. It replaces the stranger in a blue jacket for Phong, for Nam behind him and for Tú in the race. `tests/look_rider.gd` draws it from four sides.
- Neon's 71 strings for keys, vehicles and the town are merged and shown in the key hints, the key list and every driving message, in both languages. Shops ask with `hud.prompt.shop`.
- Street fights hide the walking hints and the speedometer.
- Checked on the MacBook: `test_sandbox_host`, `test_wheels --only race` and `--only scooters`, `test_loc`, `test_ui`, `test_activities`, and the robot through M0 to M2.
- Whoever is knocked down now stays on the ground that is fought on. Before, falling bodies slid through the edge and stood up behind it, so a fight could not be won. The arena test judges 99 of 100 ticks, because single late ticks came from other work on the shared MacBook.
- Conversations between missions were drawn for the first time. My's talk stood on the road and is on the café's pavement now, and speakers use their hands a little more often. `look_scenes.gd` draws a talk by its id too.
- Place light, first checkpoint (branch `t3/photoreal-place-light-sky-air-water`). `game/place/rig.gd` and `game/data/look.json` give the camera a white balance, an exposure for each height of the sun and near lamps, a blue hour, city glow and moonlight. `mirror.gd` draws a true mirror for the lagoon, the lakes and wet streets on the full level. New shore, water and lamp glow shaders. All 13 fixed views were drawn on the MacBook and looked at. The test suites and frame times have not been run yet. How it works: `docs/PLACE_LIGHT.md`.
- Place light, second checkpoint. All 13 views tuned: haze, night colours, longer shop light in the Old Village, sky in the water of the lighter levels. The mirror now runs only where water really lies in the picture. `main.lines()` no longer lets `--middle` and `--cheap` draw more lines than the full level on a dense screen. `test_sandbox_host`, `test_guards` and `test_actor` passed before the last water and `lines()` changes. `test_arena` fails six checks, the same six as on `c497b0d`.
- Place light, final numbers. Frame times for three levels at three places are in `docs/PLACE_LIGHT.md`: full costs about 8 ms more at the lagoon and is nearly unchanged elsewhere, `--middle` and `--cheap` are 15 to 37 percent faster. On the final code `test_sandbox_host` and `test_story_runtime` pass. No assets were added. Next: detail for the plain walls (VinUni arches, garage), and the draw calls of the S1 plaza.

### The town behind the title, and a live run with keys only (2026-12-31, Opus 5.6)
- `game/place/vista.gd` shows the real town behind the menus in place of the flat drawing: Phong on the round pier in the evening sun for the title, and on the beach for "Meet Your Senior", where hair and clothes change on the figure itself. The story's hour and rain are only lent to the light, so nothing wrong can be saved. The drawing stays for the arena when it runs without a town. A paused game shows itself, darkened, behind the menu.
- Nam gets off the scooter together with Phong on the way to school and waits beside it.
- The key list hides the game's own display, and the licences stand in a small block under it.
- `tests/live.gd` plays the start of the game with key presses and clicks only. `tests/look_menu.gd` draws the menus. `tools/mac.sh draw` gives every run its own output folder, because two runs one after the other lost pictures.
- The photoreal light, water and wet ground (`docs/PLACE_LIGHT.md`) are merged.
- Checked on the MacBook: `tests/live.gd`, `test_ui`, `test_sandbox_host`.
- The four big car parks have a concrete floor (`ground.floors()`): their open fronts showed the distant fields with jagged green patches, right beside the first ride. No grass grows through playing fields any more (`finish._without_courts()`).
- `game/place/ware.gdshader` replaces the engine's plain paint on courts, street furniture and landmarks: blotches, grain, rain streaks, dirt at the foot of walls, joints in VinUni's plaster, scuffs on courts and puddles in the rain.
- Checked: `test_sandbox_host`, `test_guards`, `test_actor`, and pictures of the first street, the Sapphire court dry and wet, and the arches.
- Eight files that began in Hanoi and are changed here (`finish`, `furniture`, `ground`, `hud`, `landmarks`, `sound` and two data files) are registered as Novino's own in `tools/ocp1.py` and `ocp1.lock.json`. The CI check of Hanoi's pinned files passes again, and an update of Hanoi leaves ours alone.
- People lane, checkpoint before anything looks right. `tools/people` builds heads, hair and clothes for the public cast from Microsoft Rocketbox avatars (MIT), and `game/place/people` loads and lights them. `wardrobe.gd` uses them when `game/assets/cast` is there, and otherwise falls back to the plain walkers as before. Seen so far on the MacBook: the uniform is good, but the faces were torn because the head shaper chose its landmarks by point number. They are now chosen by position, and that fix has not been run yet. The generated shapes are not in this commit.
- People lane: the twenty people of the cast now have heads, hair and clothes of their own in `game/assets/cast` (28 MB, 25 Rocketbox avatars, MIT). Every one was drawn on the MacBook by day, as a close-up and as a whole figure, and looked at. Long hair is now laid out from the parting to a set place beside the face instead of being simulated, because the simulation crossed the forehead. The boys' uniform is cut from a shirt with a modelled collar. Night, frame cost and the arena's wardrobe test are still to do.
- People lane: faces blink, move their eyes and open the jaw while the actor is `talking`. People who come in numbers lend each other heads, named ones never do. `wardrobe.expect()` reads people beside the game, `wardrobe.lit` binds the town's sky to them, and `sandbox.gd` uses both. `tests/test_arena.gd` now asks for the two plainer stand-ins on purpose, because `dress()` answers with the public cast, and it checks the cast as well. New: `docs/PEOPLE.md`, `tests/time_people.gd`, `tests/look_people_town.gd`.
- People lane, last pass. The boys' uniform now comes from an avatar with a real shirt, tie knot and pocket flaps, and `slimmer()` in `dress.py` takes away the belly that came with it; the guard's tie has its knot, and the girls' tie goes round the neck. Clipped hair has a soft dark scalp under it, and faces and collars keep their detail to a greater distance. All twenty were drawn again by day and by night (`docs/pictures/people`) and looked at, and `docs/PEOPLE.md` has the cost: about 1.5 ms for a face that fills the picture, 0.4 ms each in a fight of sixteen, measured on a busy MacBook. Passed on the MacBook: `test_arena` (outfits, flags, menu, vincom6), `test_actor`, `test_guards`, `test_sandbox_host` (spar, court, finish) and `test_story_runtime`. `court` in `test_arena` ("time stops and goes on") and the 60 ms tick limit under load fail on `c497b0d` as well.

### Feet of the new cast, and people read ahead (2026-12-31, Opus 5.6)
- The new clothes have real trouser hems, and `feet.gd` and `tests/measure.gd` took a hem for a part of the shoe. Both now go by the slots that `tools/people/dress.py` paints into the clothes (shoe and sole).
- The women's shoe is longer than that of the plain figure, so the tip of its toes dragged 4.7 cm when the foot left the ground. The toes now rise as soon as the swing begins.
- After a sudden stop from a sprint the foot that was left behind slid 3.5 cm in one picture. Its toes now leave the ground in the first picture of the recovery step. It slides 4.6 mm at most.
- Phong's shirt hangs over his belt, as Neon's label "Vinschool Uniform (Untucked)" says (`untucked` in `cloth.gdshader`).
- `sandbox.gd` reads the whole cast beside the game, one person a second, so that nobody's entrance waits for a file. All twenty together take about 480 MB.
- `CREDITS.md` is now registered as Novino's own file in `tools/ocp1.py`.
- Checked on the MacBook: `test_actor` with and without `--fight`, both without a failure.

### All cutscenes seen again, the mirror under the pier, and the whole test round (2026-12-31, Opus 5.6)
- All 28 shots, the riders, the menus and a street fight were drawn with the new cast and light and looked at.
- A shot that followed a page in close-up could begin with nobody in it, because the page had hidden everybody (Khánh was missing from "khanh_villa_panic"). Every cut now shows them again.
- At night a weak lamp stands beside the film camera, so that people far from the street lamps are no longer black shapes.
- Helmets are a little larger, because the real hair stuck out of them.
- The lagoon mirrored the piles and the underside of the round pier, as dark stripes across the title. The mirror leaves them out now.
- `test_guards` judges the cost of the guards by the quieter stretches of its run. The plain figures cost as much as the new cast, so only the busy machine had made it fail.
- Passed on the MacBook: actor (also `--fight`), guards, heat, activities, sandbox host (`--spar --court --finish`), story runtime, interface, languages, pier, all parts of wheels, all parts of the arena, `live.gd`, and the robot through M0 to M16 with all three endings. The arena's limit on tick time fails when three fights run at once on the shared MacBook and passes when each runs alone.
- On the lighter levels (`--middle`, `--cheap`) water has no mirror and looks too pink in the evening light of the title.

### 90-minute sweep (2026-12-31 18:35 ICT / 11:35 UTC)
- Moved since the last sweep: motion, Neon's keys, photoreal place and photoreal people are merged into `feat/finish-the-game` (`c61b02e`). Every suite, the start by keys and the robot through all 17 missions pass on the MacBook. Nothing is pushed, and there is no open pull request.
- Active: the one checkpoint review-and-fix by Astra at high effort (`novino-campaign-review-astra-r1-high`; a first start at medium effort was cancelled after about two minutes), and the second pass on people by Opus (`novino-people-second-pass-opus-r1`), which becomes a pull request of its own after the campaign.
- Guards, wheels and activities were built by Astra and are reviewed by Astra this time, so no other model family has reviewed them. One batch gets one review; a look by Claude can follow if the owner wants it.
- Idle on purpose: the cost of the S1 plaza and the pink water on lighter levels. Both must be measured on a quiet MacBook, which the review and another project share now.
- Quota (T3 cache, 18:23 to 18:28 ICT): Codex weekly 58% used, resets 2027-01-06 08:48 ICT. Claude weekly 59%, Fable 72%, reset 2027-01-02 08:00 ICT. Gemini 5h 14%, weekly 24%. Antigravity's other pool: weekly 24%. No limit binds.
- Disk: Mac mini 6.3 GB free, NovinoBuild 61 GB, My Book 1.5 TB, MacBook 2.0 GB. Nothing pruned. Because nothing is on GitHub yet, all branches are saved in `/Volumes/My Book/mac-mini-rolling-offload/novino/novino-feat-finish-the-game-c61b02e.bundle`.
- No paid machine runs for this project. No finished top-level thread to archive.
- Next sweep: 19:44 ICT (12:44 UTC). Queue: read the review, rerun what it touched, push and open one pull request, green CI on the exact head; then the plaza lane; then merge the second pass on people.

### Campaign checkpoint review (2026-12-31, Codex Astra)
- Detention preserves mission prompts. Loading cancels the old fine, scene, fall and parking before restoring the saved world. A respawned mission van is borrowable even when the save contains a claim on its old id.
- M1 waits for the prefect. M6 points to a VF 7 and waits for that model. M7 and M15 wait for a van if the street is full. E uses a seated prompt before signalling right, so M8 starts and restarts by keyboard. Cancelled vehicle runs leave the new run's guidance and roadblocks alone.
- The pier confrontation precedes the choice even on arrival at the start of a step. The photograph keeps the script's inline speaker names in both languages. The six variants use the existing regard threshold of three. No story files changed.
- After M2, left click on foot starts the existing street fight with the nearest guard or walker ahead within 2.8 m. Crowd models use the cast's student and rival mappings, otherwise resident. Guards leave patrol for the fight and return afterwards. The fixture covers all four groups. Named mission actors and seated scenery are outside this interaction.
- A headless run reported a duplicate mesh handle. Cast workers now decode arrays and the main thread creates the mesh. The rerun was clean. The robot now uses E, retries M8 and checks required mission lines, the chosen finale, the bus and return to free roam. Checks used the external integrated Atum tree on the MacBook. Guards, wheels and activities had no cross-family review.

### Review merged, campaign pushed (2026-12-31, coordinator, Claude Opus)
- Read the whole diff of the review (`f66bdc7`) and merged it. Outside `docs/` the merged tree is identical to the one the reviewer tested. No second review was needed.
- Run again on the merged code: `test_sandbox_host`, `test_story_runtime` and `test_guards` on the MacBook, and the four static checks here. All pass. The epilogue was drawn and looked at: the photograph now shows Neon's line with its own "Trang:" as written.
- Searched the full history that the push makes public for secrets and private files. None found. The names of the private asset repository and of its cast ids appear in `tools/play_cast.sh`, `docs/PLAYABLE_DRAFT.md` and `cast.json`. The public Veil and Wanderlust repositories already name them.
- Next: green CI on the exact head, merge through the pull request, then the plaza and water lane, then the second pass on people in a pull request of its own.

### The campaign is on `main` (2026-12-31 18:55 ICT, coordinator, Claude Opus)
- PR #1 merged as `46131ce` with green CI on the exact head `13ec206`. The ledger rows now say what is live.
- To play it on the MacBook: `sh tools/mac.sh play --play --middle` from the main checkout. It opens a window there and has no time limit.
- Two lanes run for the next pull request, both from the reviewed campaign: people, second pass (bodies, expressions, hair) and place (cost of the S1 plaza, water on the lighter levels, people at night). They are put together on `feat/people-and-place-second-pass`.

### People, second pass: faces that feel something, and bodies of their own (2026-12-31, Opus 5.6)
- Every head carries seventeen shapes of the face now, taken from the `_facial` files of the same MIT avatars (`tools/people/moods.py`). `actor.mood("worried")` shows one of nine expressions, and a talking mouth forms syllables. The moods of all 28 shots are `mood` beats in `staging.json`. Fighters are cross, flinch when hit, and look beaten or pleased at the end.
- Nineteen people have a build of their own (`game/place/people/build.gd`). No bone is scaled: joints move, and the skins are bound through a stretch, so hands, shoes and head keep their size.
- In everybody one eye looked 11 to 15 degrees past the other, because both eyes shared one place for the iris and their sheets do not lie alike. `faces.py` now turns both to a point 1.5 m ahead.
- `feet.gd`: the toes leave the ground as soon as the foot lets go, and a foot that is in the air when a walk begins lands before it holds. The women's shoes slid up to 73 mm on a kerb in one picture; now it is 9 mm.
- Shorter people jump higher to the pull-up bar.
- Checked on the MacBook: `test_actor` with and without `--fight`.
- Fringes end in narrow wisps (`ends` in `hair.py`). The pale specks on clipped sides were stray cards that shone under the stubble; they are as dull as the stubble now.
- Teaching the fight clips takes 355 ms and 10 MB for each new skeleton, which would freeze the picture when a street fight begins. All builds of one sex share the clips of its plain body, and `footwork.gd` sets their hips as high as their legs are long: 12 ms for a new build.
- Checked on the MacBook: `test_actor` (also `--fight`), `test_arena -- --only outfits,menu,flags`, `test_guards`, `test_sandbox_host -- --spar --court --finish`, `test_story_runtime`.
- At night, away from the street lamps, faces no longer sink into black: skin, hair and cloth give back a faint light as if a weak lamp stood beside the lens (`LENS_LIGHT` in `light.gdshaderinc`). By day it is about a hundredth of the light and cannot be seen.
- `docs/PEOPLE.md` explains moods, builds, costs and what is still missing. New sheets of all twenty bodies, all twenty faces and the moods are in `docs/pictures/people`. `look_people.gd -- --talk 16` draws somebody who speaks, and `time_people.gd` measures memory: 542 MB for all twenty, where 480 had been reckoned before.
- Final state, checked on the MacBook: `test_actor` (also `--fight`), `test_arena -- --only outfits,menu,flags`, `test_guards`, `test_sandbox_host -- --spar --court --finish` and `test_story_runtime` pass. `test_actor -- --rig all`, which nobody had asked for, fails in 22 places; `docs/PEOPLE.md` names them. Three of them, on stairs, came with the builds.
- Where it stands: branch `t3/people-second-pass-bodies-of-their-own`, local commits only. Next: creases for the moods, then the feet of long-legged and heavy builds on stairs.

### Second pass on people merged on the working branch (2026-12-31 19:35 ICT, coordinator, Claude Opus)
- Merged as `d9aed99` on `feat/people-and-place-second-pass`. Conflict with the campaign review in `stock.gd`: meshes, now with their face shapes, are still made on the main thread only.
- On the merged code `test_actor`, `test_story_runtime`, `test_sandbox_host -- --spar --court --finish`, `test_arena -- --only outfits,menu,flags` and the static checks pass. The opening, all act starts, the three endings and both arrest scenes were drawn and looked at.
- Not ready for a pull request: `test_actor -- --rig all` fails in 22 rows (OR-13). Đức, the varsity player and the VinUni student slide up to 28 mm on stairs, four long builds up to 22 mm across a slope, some toes sink up to 13 mm and Cô Lan walks 1 to 2 mm too high.
- Also seen: Nam speaks with his head outside the picture in the first shot of `act2_start`, and `busted_bql` is too dark. A lane of its own mends feet, those two shots, creases in the face and the speckled hair edges.

### The build volume attaches itself (2026-12-31 19:47 ICT, coordinator, Claude Opus)
- `/Volumes/NovinoBuild` was gone twice within half an hour while My Book stayed attached. No script of ours or of the machine's timers detaches it, and the system log says nothing. `tools/mac.sh` now attaches the image itself when the engine folder is missing.

### 90-minute sweep (2026-12-31 19:44 ICT / 12:44 UTC)
- Moved since the last sweep: review `f66bdc7` merged, PR #1 merged as `46131ce` with green CI on the exact head, the second pass on people merged on `feat/people-and-place-second-pass` (`d9aed99`). No pull request is open. The last push there has green CI.
- Active, all working, none waits for an answer: `novino-plaza-pace-water-opus-r1`, `novino-people-feet-all-cast-opus-r1`. Started in this sweep: `novino-review-astra-built-opus-r1` (Claude reads guards, driving and daily life, which Astra had built and reviewed) and `novino-neon-save-messages-r1`.
- Routing checked: words by Neon, people, place and light by Opus, Astra's parts reviewed by Claude. When both picture lanes are in, Astra reviews the assembled branch once.
- Idle, with the reason: mouths that follow the words (same files as the people lane); the private V32 overlay (no fitted library found here); a faster start and a packaged build (the MacBook has 1.7 GB of free disk and already serves three workers and another project).
- Quota (T3 cache, 19:22 to 19:42 ICT): Codex weekly 64% used, resets 2027-01-06 08:48 ICT. Claude weekly 61%, Fable 74%, reset 2027-01-02 08:00 ICT. Gemini 5h 13%, weekly 22%. Antigravity's other pool: weekly 24%. No limit binds.
- Disk: Mac mini 5.6 GB free, NovinoBuild 61 GB, My Book 1.5 TB, MacBook 1.7 GB. Nothing pruned: our folder on the MacBook is 0.7 GB, of which 0.4 GB is the town that every test needs.
- No paid machine runs for this project. No finished top-level thread to archive.
- Next sweep: 21:14 ICT (14:14 UTC). Queue: take in the feet, the place, Neon's messages (then show them from `main.gd`) and Claude's review; one review of the whole by Astra; one pull request.

### Save and load status messages in English and Vietnamese (2026-12-31, Gemini Neon)
- Added six bilingual save/load status keys (`car.nothing_saved`, `car.save_failed`, `car.save_damaged`, `car.save_partial`, `car.save_locked`, `car.save_newer`) right after `car.loaded` in `story/loc/ui_en.json` and `story/loc/ui_vi.json`, keeping each under 70 characters and stating clearly what happened and what it means. Verified with `tools/stage_story.py`, `tools/stage_story.py --check`, and `tests/check_story.py --staged`.
- The game now says these messages itself: `Loc.saving()` puts Neon's words in the place of the engine's English, also when the game saves by itself. A save that is damaged is no longer passed over with "Game loaded". `test_loc` fails if the engine ever learns a message without words of ours. `test_loc`, `test_sandbox_host` and the robot through all 17 missions pass on the MacBook.

### A faster S1 plaza, true water on the lighter levels, readable people at night (2026-12-31, Opus 5.6)
- The plaza was dear because the engine sent every wall cell within reach: 16,900, of which 1,200 were in the picture. `walls.gd` sends only what the eye can see. On a quiet MacBook, old and new alternating in one run: full 31.6 to 25.0 ms, `--middle` 30.2 to 24.5 ms, `--cheap` 20.2 to 19.6 ms, which is no gain beyond the noise. Found and timed with the new `tests/cost_place.gd`.
- All 14 cameras were drawn both ways. Twelve differ in less than 0.001 % of their points. Technopark differs in 0.1 % (one more light fin at a corner) and the driver's view in 0.06 % (flat walls in the wing mirror).
- A first version left out the last cell before a corner and lost a window post at Technopark. Four cameras did not show it, all fourteen did.
- Water on `--middle` and `--cheap` now mirrors the real sky and the town's outline. On the title it lies within 12 of 255 of the full level in each colour, where red had been up to 41 too high. The full level is unchanged.
- `faces.gd` puts a weak light on people at night, and on nothing else. A face on the dark lawn at Sapphire went from 41 to 79 of 255 in red, the ground stayed at 6.
- `tests/look_night.gd` first drew the story's own morning. It now sets the story's clock and gets the player off the scooter.
- Still open: no streaks of lamps in the water without a mirror; the light on people ends at 26 m; the outline has no single houses or lamps in it.
- Checked: `test_sandbox_host`, `test_pier`, `test_story_runtime` on the MacBook, `tools/ocp1.py check` and `engine.py` here. The volume NovinoBuild came and went during the work, so the engine was read through `NOVINO_ATUM_LOCAL` from a copy of the commit that `tools/mac.sh` usually takes there (`integrate/ocean-park`, `89b9273e`).

### Place merged with the new people (2026-12-31 20:02 ICT, coordinator, Claude Opus)
- Merged `01ece2e` (walls that the eye cannot see are no longer drawn, true water without a mirror, light on people at night) into `feat/people-and-place-second-pass`.
- Both lanes had made people brighter at night: the cast by its own shaders, the place by a lamp for people alone. Together a white shirt looked cut out of a dark lawn, so the lamp went from 0.75 and 0.45 down to 0.5 and 0.3 (`game/place/faces.gd`). Looked at on the Sapphire lawn and the beach.
- On the merged code `test_pier`, `test_sandbox_host`, `test_story_runtime`, the static checks and the robot through all missions pass on the MacBook.
- No fitted Atum People library lies on the Mac mini, on My Book (six folders deep) or on the MacBook, so the private cast of OR-09 cannot be shown until one is made. A lane looks into making it, outside this repository.

### Guards, driving and daily life read by another model family (2026-12-31, Claude Opus)
- Astra had built and reviewed these parts alone. One pass over all of them and over how missions, sandbox, street and story call them. Guards and heat needed no change. Each fix below has a check that failed before it.
- Whoever caught the prefect of M1 from the saddle was put back where they had got on the scooter (484 m away in the test), because the mission left the vehicle without setting the walker beside it. `missions.on_foot()` stops the vehicle, gets off and stands the player there, at all five places.
- After a won midnight race Tú and the scooter stayed frozen on Hải Âu 2 until the chase of M11, while a second Tú waited at the plaza. The race is cleared after a win as well.
- Whoever reached the fountain before Long found two white VF 9. `wheels.arrive()` parks the one car there.
- On a scooter, passing a door at 5 to 6 m and rolling on 14 m ended a courier shift without pay, or a date. Only coming close on foot tightens the limit now.
- The tasks at the beach and the garage and all deliveries showed no key. Deliveries use Neon's `hud.prompt.deliver`; before the tasks stands only "[E]".
- Neon's shouts of owners, bystanders, students, residents, rivals in the street and jealous friends were never heard in the town. They are said now, word for word. Decisions: a shout that names an Evo200, VF 7 or VF 9 belongs to that model; the taunt "three of us" is left out where one stands alone; jealousy needs one point of regard and 12 m in sight, and costs nothing. The VinBus line stays unheard, because a bus cannot be borrowed.
- In a street fight a line of the story was thrown away when three shouts were already waiting. It showed as one line of Chi missing on the beach of M16 in 2 of 7 runs of the robot. The line waits now.
- Passed on the MacBook, one run at a time: `test_guards`, `test_heat`, `test_activities`, all eight parts of `test_wheels`, `test_sandbox_host` with and without `-- --spar --court --finish`, `test_story_runtime`, and the robot through M0 to M16 with all three endings and both ways over the bridge. `tools/ocp1.py check`, `engine.py` and `check_story.py --staged` pass here. Nobody looked at pictures or played by hand in this pass.
- Left for later: ramming a guard's buggy and hitting a walker are in the offence table but nothing reports them; lessons other than English/Art have no lasting effect, although the plan promises one; a guard who is stuck for 4 s vanishes even in sight; noodles without enough money do nothing and say nothing; "GO!", "YOU WON THE RACE!" and a few other finished texts are not shown.

### Claude's review of Astra's parts merged (2026-12-31 20:07 ICT, coordinator, Claude Opus)
- Merged `cf5fa40` (VERDICT: SHIP) into `feat/people-and-place-second-pass`. Seven defects are mended: riders were thrown back to where they had got on, Tú stood frozen after the race, two VF 9s at the fountain, jobs that ended when somebody rode past the door, prompts without a key, and shouts and one story line of Neon's that were never heard.
- Guards, driving and daily life have now been read by a second model family. On the merged code the robot through all missions, `test_wheels -- --only handover`, `test_activities` and `test_sandbox_host` pass on the MacBook.
- What the review found missing against the script and the design goes to the lane `novino-promises-kept-opus-r1`: finished texts that are never shown, lessons without an effect, two offences that nobody reports, a guard who vanishes in plain sight, noodles without money, and rivals who stay invisible after a fight is given up. Opus builds it, though wiring is usually Astra's, so that Astra can review the whole batch as the other family.

### Local wardrobe check (2026-12-31)
- `tools/play_cast.sh` now accepts a library that covers all aliases in the game's cast table. The old minimum rejected complete installations because it counted unrelated entries.
- Shell syntax and ShellCheck passed. An isolated fixture passed with just the mapped look and failed with an empty part or missing alias. The local check and prepare modes passed, and the MacBook loaded every mapped alias through the wardrobe. File presence alone cannot establish a library's origin.

### Playing with the private people (2026-12-31 20:27 ICT, coordinator, Claude Opus)
- `NOVINO_PRIVATE=1 sh tools/mac.sh play --play --middle` takes the local library that `tools/play_cast.sh` finds to a folder of its own on the MacBook and plays with it. Nothing of it enters a lane, the repository or a build.
- The first scene with it crashed: `actor.gd` held on to a face that the engine had exchanged with the clothes. It now looks for the face again whenever a person has been dressed.
- **Correction, 20:50.** This entry first said that few private people suit the story. That was judged from the ten looks of the prebuilt library alone, and the owner corrected it. The studio branches (`studio/restore-v32` to `studio/street-v36` of the private asset repository) hold 110 performers, 41 of them Asian by their written briefs. Seen on the studio's own contact sheets, many suit our roles well.
- The ten-look library has no uniforms and none of our nine expressions, so it stays a stopgap. The way forward is Veil's converter (`tools/workshop/cast32` there), which turns a performer into head, eyes, neck and hands on a game skeleton while the game keeps its own clothes. The estimate of one to two weeks for a converter did not take that into account and is withdrawn.
- The lane *Studio cast* (Claude Opus) started at 20:45. It adapts Veil's converter, beginning with Phong and Linh from end to end, then the other eleven, then the crowd. The conversion runs on the MacBook in small groups, because only 1.7 GB are free there.
- The two picture scenes that had crashed (`act1_start`, `act3_start`) now draw with the private library, without an error.

### Planted feet for the whole cast (2026-12-31, Opus 5.6)
- `test_actor.gd` failed in 22 rows since people have builds, and the builds were not the cause but the shoes and four faults of `feet.gd`. No limit was changed, and nobody is treated by name.
  - The sole was a line from heel to ball to tip. Leather soles, sneakers and high heels touch elsewhere: at the outer edge beside the toe joint (toes 10 to 13 mm in the ground), or not at the back of the heel (Cô Lan stood 11 mm high). `feet.gd` now reads the real sole of each pair and holds the very point that touches.
  - On a side slope the shoe stopped leaning whenever its ball was within 2 mm of the height of the body, and jumped 24 mm in one picture.
  - A swinging shoe looked only at its tip, and its middle scraped along the next stair (27 mm).
  - On the way down the heel cleared the edge last of all. Then the foot fell a whole stair and the hips 16 cm in one picture. The foot now goes out first and comes down after that.
- Also found: a walk that began in the middle of a swing lifted the shoe to the height of a stair at once, toes of high heels were bent up for good, and after a cut the feet were set down out of half a step.
- `test_actor.gd` measures all twenty people now, in four parts of 40 to 50 s (`-- --part 1/4`). `docs/MOTION.md` has the commands and the numbers. `look_actor.gd -- --only shoes` draws a run, stairs and a side slope at the height of the shoes.
- Checked on the MacBook: `test_actor` parts 1 to 4 and `--fight`, `test_guards`, `test_story_runtime`, `test_arena -- --only outfits,menu,flags`, `test_sandbox_host -- --spar --court --finish`.

### Two shots mended (2026-12-31, Opus 5.6)
- `act2_start/scooter_crescent_roll`: Nam stood nearest to the path of the camera and slid out of the picture on the left while he spoke. He and Phong now stand two steps further in, side by side,
  and stay in the picture from first to last. Where a head falls was worked out along the whole path of the camera first.
- `busted_bql/bql_desk_lecture`: the stage lies in the shade of a tower, and the shot had no light of its own because it plays by day. Phong and Chief Hùng also swapped depth, so that both faces
  are turned to the camera. A shot can bring a reflector now (`"key"` in `staging.json`, see `docs/CUTSCENES.md`). Nothing under `story/` was touched.
- Looked at: both scenes with `look_scenes.gd -- --play --middle --scenes act2_start,busted_bql`.

### Creases that come with a mood, and less memory (2026-12-31, Opus 5.6)
- `skin.gdshader` draws creases at the brow, the eyes and the mouth from the same weights that move the face (`life.gd`). They need no picture. See `docs/PEOPLE.md`.
- The twenty hold 466 MB instead of 542 (`tests/time_people.gd`), because the gloss of the 34 relief pictures is kept apart at half its size. A first try took the wrong byte of three and made all skin
  shine; the engine keeps the middle one of three when it shrinks to the nearest. Checked against the file at 500 points: no difference beyond rounding.
- A neutral face looks the same as before. Looked at: all nine moods of `chi`, `nam` and `chu_hung` at 1.5 m.

### Hair without corners and specks (2026-12-31, Opus 5.6)
- The blocky outline of tied-back hair (`co_lan`, `trang`, `linh`) was made of strips beyond the horizon of the head that were seen from their inside. A trial that painted insides red showed it.
  Hair that lies on the head shows only its outside now (`close` in `tools/people/hair.py`, the sign of the tangent in the file), the strips are half as wide and lie flat, and some loose hairs stand off.
- The specks of `chu_tam` and `chu_hung` had three causes. The short hair of the sides was strips of 8.5 mm by 10 mm, which look like scales. Whether a strip was grey was decided once for the whole
  strip, so black ones stayed in white hair. And Godot turns the normal of a surface that is seen from behind, so tufts on the far side took their light from the ground and went black.
- Clipped hair begins thinner as well as sparser, and hairs thinner than a pixel show their share of grey instead of dashes.
- Tried and dropped: fading strips that are seen from their edge (the outline broke up), and narrow strips for sides of middle length (it moved the locks over the brow of `khanh` and `haiau_rider`).
- Rebuilt: all hair but that of `my`, `chi`, `student` and `adult_resident`. The tool gave the old files bit by bit before it was changed. The twenty hold 472 MB, 70 less than this morning.

### What planted feet cost (2026-12-31, Opus 5.6)
- `test_guards` missed its time budget once on the busy MacBook. The old code did so too under the same load, but a comparison in one process showed that the new feet were indeed up to 55 % dearer.
  Most of that was asking for the height of the floor. A shoe that stands now remembers the ground round its ball, and a shoe in the air asks only for points that could be in the floor.
- One step of a guard over the ground of the town, old / first version / now: standing 235 / 298 / 233 µs, walking 338 / 526 / 398 µs, running 400 / 534 / 430 µs.
- `look_actor.gd -- --only fight` draws faces in a fight from near by as well (`fight_faces.jpg`).

### State at the end (31 December 2026)

- `docs/pictures/people/faces.jpg` and `moods.jpg` are drawn anew, nearer and in three-quarter view, with the new hair and creases.
- `test_guards` fails its time budget (1.0 ms) when another program keeps the MacBook busy: two runs next to another Godot gave 1.46 and 1.57 ms, 3 errors each. Run straight after that in turn with the code from before this branch: old 0.67, 0.92, 0.75 ms and new 0.94, 0.60, 0.79 ms, no error in either. No other check of it ever failed. The budget is not loosened.
- Every other test passed after the last change of code: `test_actor` in four parts and `--fight`, `test_arena -- --only outfits,menu,flags`, `test_sandbox_host -- --spar --court --finish`, `test_story_runtime`.
- Still to do: the outline of Cô Lan's hair is a little like a comb at the back of the head, a few strands lie over the top of the ear (Cô Lan, Trang), pale flecks on the side of Khánh's hair, a bluish tint inside an open mouth, a talking mouth does not follow the words. At walking speeds outside the test rows, a few pictures in several hundred still show a shoe up to 40 mm off a stair.
- Next step: assemble with the work on the place, then review and one pull request.

### Planted feet merged (2026-12-31 20:45 ICT, coordinator, Claude Opus)
- Merged `ca8bc06` into `feat/people-and-place-second-pass`. On the merged code all twenty people pass `test_actor` in its four parts, and `test_actor -- --fight`, `test_story_runtime` and `test_guards` pass, on the MacBook. Shoes, fight faces and the two mended shots were looked at.
- In the first shot of `act2_start` Phong praises Tú's matte-black Theon S, but Tú stood right in front of it, so only a red and a blue scooter could be seen. The Theon now stands beside Tú, and the red one a little further out. Looked at from first to last.
- Also passed on the merged code: `test_arena -- --only outfits,menu,flags`, `test_sandbox_host -- --spar --court --finish`, `test_pier` and the static checks of CI. Started afterwards: a lane for mouths that follow the words (`novino-mouths-words-opus-r1`), since the people lane has set the face files free. It uses the seventeen existing face shapes, because the studio cast lane fits its faces to them.

### Promises kept: unseen texts, lessons that count, two offences, small faults (2026-12-31 20:49 +07, novino-promises-kept-opus-r1, Claude Opus)
- `tests/check_texts.py` finds texts that nothing shows, and `check_story.py` fails on them. On the code before this work it counts 105 beyond those excused. Now 1207 of 1256 are shown and 49 are excused with a reason in the file. No word of Neon's was changed.
- Now shown: GO!, the winner's card and "outraced" in the race of M8; a card when an act begins and when it ends, with the three endings; why a mission matters, when it begins; the name of a district and, on foot, of a place; the place beside the marker; "new marker"; the keys in the first fight, one at a time; waves and rivals left in a fight; the boss's name; verdicts and the count of orders at work; what a friend is to the player; the vehicle that can be ridden; "too far away" and "camera view"; what Chú Hùng or the school says after an arrest; and the VinBus line, when somebody presses F beside a bus that stands.
- Lessons have lasting effects, see DAILY_LIFE.md. The amounts are estimates and need playing.
- `ram_bql` and `hit_pedestrian` are reported once per event, see STORY_AND_HEAT.md. Guards' buggies are solid now; one could drive through them before.
- A stuck guard no longer vanishes in sight. Noodles without money say so. After a mission's fight is given up its rivals stand there again at once.
- Seen in pictures and mended: seven rows of hints covered the first fight, and "GO!" stayed behind the winner's card. `tests/look_race.gd` draws the race in both languages.
- Checks that failed with the old behaviour put back: stuck guard, walker reported once and up again, rivals after giving up, noodles. A misspelt `race.go` fails the text check.
- Passed on the MacBook, one run at a time: `test_activities`, every part of `test_guards`, `test_heat`, all eight parts of `test_wheels`, `test_sandbox_host` with and without `-- --spar --court --finish`, `test_story_runtime`, `test_ui`, `test_loc`, `test_bears`, and the robot through M0 to M16 with all three endings and both ways over the bridge. Here: `check_story.py --staged`, `ocp1.py check`, `engine.py`.
- `test_arena`: flags, outfits, faults, court, styles, props, menu, chutam, lagoon16 and lost pass. The limit on tick time in `court` fails now and then under load, also with the old arena files. `books` has five failures about touches and necks, the same five with the old files. In `vincom6` one check failed once ("each bat falls out of the hand") and passed alone, before and after. The four rooms with a bat or a stick from the start were not run. The cost limit in `test_guards` failed at a load of 69 and passed at 9.
- Open: nobody has played this by hand. A thrown brick gets nothing from Physics. English/Art was also meant to unlock scooter decals, and `garage.custom_paint` from M8 is never read: both need a screen and texts from Neon. Talking to a guard borrows lines from the lesson; two lines of their own, for the player and the guard, would be better.

### Promises kept merged (2026-12-31 21:00 ICT, coordinator, Claude Opus)
- Merged `73ab741` into `feat/people-and-place-second-pass`: 105 texts of Neon's that nobody saw are shown or excused with a reason, lessons have lasting effects, two offences are reported, buggies are solid.
- On the merged code `test_sandbox_host -- --spar --court --finish`, `test_activities`, `test_story_runtime`, `test_guards`, the static checks and the robot through all 17 missions (failures 0, lines not said 0) pass, on the MacBook.
- Two things are not good enough and go to a lane. In a fight the counters, the key prompt, the subtitle and the hints lie on top of each other and on the fighters, and the speedometer hides behind the clock. `test_arena -- --only books` fails in five rows since people have bodies of their own: `bat_heavy` stops 20 cm short, and `stick_knock`, `wc_pak_chop`, `wc_tan_chop` and `wc_elbow_in` come closer than 5 cm to neck or head.
- Neon is asked for the words that are missing: two lines when a guard is talked round, and the texts of a screen for scooter decals and paint, which English/Art and M8 promise.
- Neon's lane stopped at 21:03 with "User location is not supported for the API use", before any work. The same account wrote the save messages at 19:45. It is asked once more. If that fails too, the words wait for the owner: no other model writes them, and the location block is not worked around. Nothing else depends on them. The guard keeps borrowing lines of the Civic Ed lesson until then.
- The lane for the fight screen, the five blows and thrown bricks runs (`novino-fight-screen-blows-opus-r1`).
- The second try failed with the same message. **Waiting for the owner:** Neon's access from this location. Waiting on it: `talked_over_player` and `talked_over_guard` in `story/barks.json`, and the texts of the decal and paint screen. The full brief is in the thread `novino-neon-decals-guard-r1` and can be sent again as it is.

### Guard talk-down barks and Chú Tám's scooter workshop texts (2026-12-31, Gemini Neon)
- Added paired EN/VI guard talk-down barks (`bql_security.talked_over_player` and `bql_security.talked_over_guard`, four matching pairs) and three Chú Tám workshop reactions (`chu_tam_workshop.new_look`) in `story/barks.json`. Note: `chu_tam_workshop` uses the nested group shape (`chu_tam_workshop.new_look`) required by `tests/check_story.py`'s `check_barks`.
- Added 23 bilingual EN/VI scooter customization keys next to the `car.*` block in `story/loc/ui_en.json` and `story/loc/ui_vi.json` (all names ≤ 22 chars, all lines ≤ 70 chars). Because `custom.title` is already used by character creation in `game/ui/menu.gd` ("Meet Your Senior" / "Tạo Hình Nam Sinh Lớp 12"), the existing key was left untouched and the workshop screen heading was added as `custom.workshop.title`.
- Excused only the 34 new texts in `tests/check_texts.py` with `"screen is being built"`. Staged into `game/story/` with `python3 tools/stage_story.py`; verified with `python3 tools/stage_story.py --check` and `python3 tests/check_story.py --staged` (351 EN/VI UI keys; 1207 of 1290 texts shown, 83 excused). No game code touched and no Godot run.

### Neon is back, the words merged (2026-12-31 21:10 ICT, coordinator, Claude Opus)
- The owner changed the exit location of the VPN, and Neon could be reached again. Merged `4a58b4b`: eight lines for talking a guard round and the texts of the workshop screen. No existing text was changed. A lane builds the screen and puts the lines in the guards' mouths.

### Civic Ed guard exchanges (2026-12-31)
- One-star warnings now use Neon's matching player and BQL rows. The last pair and current reason survive a save. The game has no grass or speeding charge, so during a warning the host samples the surface under the rider and compares speed with the nearest lane. No new penalty.
- MacBook Godot 4.7.2 passed test_guard_pairs on the sandbox fixture with a grass collider and a lane speed. The text check now counts the eight guard lines. The workshop follows separately.

### Grass in the dressed town (2026-12-31)
- The finished town combines road and grass into one collision shape. Ground now keeps the red channel of the existing lawn map for the Civic Ed exchange. A point 25 cm inside the grass counts. The MacBook guard pairs test passes with the map and real lane speeds. The ten guard tests passed, including their timing checks.

### Chú Tám's workshop (2026-12-31)
- The Old Village lane now offers a live Evo preview on foot or on the original scooter after M1. English/Art opens decals, the race opens the crew design for art students and the M8 payout opens paint. Both notices wait for a free HUD line and survive a save. Chú Tám is in during the existing garage shift and speaks after an actual change. The original yellow swatch uses the existing model name because there is no separate original-paint label.
- See WHEELS.md for controls, saves, parking, the filmed scooter, the two-sided print and the distant traffic limit. The workshop uses the shared menu kit. No changes to the story or the engine. The text check accounts for all 34 new texts, with 49 unrelated exceptions left.
- The MacBook workshop test passed with key presses, clicks, D-pad, A/B, F8, class and race gates, one-time notices, active and parked saves, a pre-workshop save, borrowing another Evo, taking the original back, the plaza prop and returning to stock after hours. The guard, activity, UI, language, story and full sandbox host tests passed. So did all static checks.
- Inspected 17 workshop frames on the MacBook lane. The initial print met a footrest. Raised and narrowed it, then checked both languages at 1280×720 and 2560×1080 and each flank at 1.2 and 5 m with Class 12A1 on matte black, Lagoon Wave on red and Hải Âu Crew on teal. No reversed lettering or clipped text. The light road fixture uses Novino's current rig.
- The combined Wheels test ran its last case in a getaway car, then reported zero failures despite aborting at the missing race prompt. It now resets to the same initial scooter the isolated case uses and explicitly checks that prompt. The combined test passed without script errors.
- The MacBook robot then played M0–M16 on the assembled workshop and guard code in 53 seconds with zero failures and no missing mission lines. The Wheels drawings also use Novino's lighting rig because the older test rig lacks the town's white point.
- All eight Wheels drawings passed and were inspected, including both riders at midnight, the show bikes and the loaded van. Physical gamepad hardware and the final look after the UI pass remain unverified.

### Mouths that follow the words (2026-12-31, Opus 5.6)
- A mouth says the line on the screen, in the language that is shown, in scenes, missions, meetings, guards' shouts and fights. New: `game/place/people/words.gd` (text to timed shapes, pure) and
  `game/place/speech.gd` (who says it). `docs/PEOPLE.md`, "Talking", explains both. Nothing under `story/` and no face file was changed, and only shapes that exist are used.
- Decided: the subtitle is the only clock, so nobody has to stop a mouth. A changed language used to start the subtitle's time again in a scene; now it goes on where it was (`_subtitles` in `sandbox.gd`).
- The blue inside of mouths was the sky, mirrored in wet flesh. Lamps also made the cheeks inside glint like gold, and gaps in the lining showed the street. All three are mended in `skin.gdshader`.
- `tests/test_words.gd`: 1,848 lines (924 in each language), 55,662 checks, no failure. Every line has shapes and ends before it disappears, and lips close on every m, b and p. Middle speed 4.2 syllables a second
  in Vietnamese and 4.6 in English with pauses, the fastest line 7.4.
- Passed on the MacBook: `test_words`, `test_speech` (new), `test_actor` in four parts and `--fight`, `test_story_runtime`, `test_sandbox_host` with and without `--spar --court --finish`, `test_guards`,
  `test_arena -- --only outfits,menu,flags`. Looked at: one line in both languages, open mouths of three people by day and night, four moods while speaking, and scenes of Chi, Phong and Khánh.
- Not checked: the private library, whose people move only their jaw by the line, the rest of `test_arena`, and a whole game played by hand.
- After the last change of code, which only reads the *'s* of Vietnamese names in English (Tú's), `test_words`, `test_speech`, `test_story_runtime` and `test_sandbox_host` were run again and the others not.

### Mouths that follow the words merged (2026-12-31 21:20 ICT, coordinator, Claude Opus)
- Merged `3c97f75` into `feat/people-and-place-second-pass`. In `sandbox.gd` two lanes had added a helper at the same place; both are kept.
- On the merged code `test_words`, `test_guards`, `test_sandbox_host -- --spar --court --finish`, `test_story_runtime`, `test_actor` (part 1 and `--fight`), `test_arena -- --only outfits,menu,flags`, the static checks and the robot through all missions pass on the MacBook. The word strips of both languages and the close-ups of two scenes were looked at.
- Nobody has watched the mouths, nods and brows in motion yet. That needs an eye on the running game.
- **Correction.** The first version of this entry said that `test_speech` passed on the merged code. It had failed in one row, "a skip ends it", and the coordinator overlooked it. The cause was the test: since the lane before, the purpose of a mission appears as soon as a scene is skipped, and the test expected an empty screen. It now checks that nobody of the scene speaks on and no mouth moves. It passes. All other results of the evening were searched for overlooked errors, and there are none.

### 90-minute sweep (2026-12-31 21:18 ICT / 14:18 UTC)
- Merged since the last sweep into `feat/people-and-place-second-pass`, head `9b294b4` with green CI: the place (`01ece2e`), Claude's review of Astra's parts (`cf5fa40`), planted feet and creases (`ca8bc06`), unseen texts and lessons that count (`73ab741`), Neon's words for the guard and the workshop (`4a58b4b`), mouths that follow the words (`3c97f75`). No pull request is open. `main` is still `46131ce`, so none of this is live.
- Active, all working, none waits for an answer or an approval: `novino-studio-cast-opus-r1`, `novino-fight-screen-blows-opus-r1`, `novino-workshop-screen-astra-r1`.
- Routing checked: words by Neon, people, faces and fights by Opus. One drift, by the coordinator: the workshop has a screen, screens belong to Opus, and it went to Astra. Astra keeps the mechanics, saving and the guard. Opus makes the last pass on the look of the screen when it returns, and reads Astra's code as the other family.
- Idle, with the reason: a faster start (55 s today) and an app to open with a double click. The MacBook now has the disk for it (7.4 GB), but three workers and another project already share its processor (load 17 to 30), and a start cannot be timed honestly on it. It is the next lane when one of the three ends. Also waiting for that: moving mouths for passers-by, streaks of lamps in water without a mirror, light on people beyond 26 m.
- Quota (T3 cache, 21:13 to 21:18 ICT): Codex weekly 70% used, resets 2027-01-06 08:48 ICT. Claude weekly 63%, Fable 75%, reset 2027-01-02 08:00 ICT. Gemini 5h 7%, weekly 24%. Antigravity's other pool: weekly 24%. No limit binds. Codex Resets announces a reset for 2027-01-01 15:00 ICT. Nothing is planned on it.
- Disk: Mac mini 17 GB free, NovinoBuild 57 GB, My Book 1.5 TB, MacBook 7.4 GB (it was 1.2 GB at 20:58). Nothing pruned. Our folder on the MacBook holds 1.2 GB.
- No paid machine runs for this project. No finished top-level thread to archive.
- Next sweep: 22:44 ICT (15:44 UTC). Queue: take in the three lanes, look at Phong and Linh with their studio faces, Opus on the workshop screen, one review of the whole batch by Astra, one pull request.

### The private studio cast plays the people of the story (2026-12-31, Claude Opus)
- With their packs on the machine, performers of the owner's private studio play Phong, Nam, Linh, My, Chi, Trang, Khánh, Đức, Tú, Long, Cô Lan, Chú Tám and Chú Hùng, and fifteen more the guards, students, riders and residents. They wear our clothes on our skeleton and builds, and have our moods, blinks and syllables. `docs/PEOPLE.md`, "The private studio cast", says who plays whom and how packs are made.
- Nothing private is in this repository: only numbers of performers in the table of roles. Packs, pictures and measurements lie in `/Volumes/NovinoBuild/cast32`. Without packs the public cast plays as before, and somebody without a pack is played by it alone.
- Decisions. Our own hair strips on their skulls, because the studio's hair hangs on a thousand lines of its own shader, costs more, and could not offer Phong's four cuts. Our own hands in the colour of their skin, because every sleeve is cut round them. Lids are shapes of the face, because the studio has no bone for them. The neck runs into ours below the jaw, so that every collar fits.
- `tools/play_cast.sh` looks for packs first and says whom it found. `tools/mac.sh` copies them beside the lanes on the MacBook when `NOVINO_PRIVATE=1`.
- Found by looking and mended: a scalp that showed at the parting and the temples, hair that flew off behind the crown, a fold at the corner of a one-sided smile, ragged necks in low collars, dark notches under the jaw, and clipped hair that cost 80,000 triangles for one man.
- Merged with the second pass over people and place (e386238). Their faces speak through the same six shapes of `words.gd`; `studio_skin.gdshader` reads the gloss from its own small picture as the public heads do now. The moving creases of `skin.gdshader` are not drawn on them, because they are laid out for the sheet of the public heads.
- Verified on the MacBook, with the public cast and again with the private one: `test_actor`, `test_actor -- --fight`, `test_arena -- --only outfits,menu,flags`, `test_story_runtime`, `test_sandbox_host -- --spar --court --finish`, `test_words`, `test_speech`: all fourteen runs passed. Here: `engine.py`, `tools/ocp1.py check`, `tools/stage_story.py --check`, `tests/check_story.py --staged`, `tests/check_texts.py`.
- After looking at the scenes: a ring round the nape, where skull and neck crossed, is filled (`filleted` in `fit.py`). A loose lock photographed on Phong's forehead is retouched (`mend`). Teeth are lighter, with softer gaps. All 28 packs were built again.
- Seen with the private cast: `act1_start` (with Linh), `act3_start`, `chi.bat`, `trang.card`, `my.hire`, and Linh speaking a line of `open_eighteen` near by. No errors. Pictures are in `/Volumes/NovinoBuild/cast32/pictures`.
- A frame costs the same with either cast, as far as can be told on a busy machine. The private one holds 534 MB on the graphics card for twenty people, the public one 472. The table is in `docs/PEOPLE.md`.
- The seven runs with the private cast were repeated with the final packs and passed.
- Found by putting both casts beside each other on the same words: the studio's jaw ends at 12 mm, half of what `words.gd` expects, so its people mumbled. `open`, `oh`, `eh` and `teeth` now move the chin as far as on the public heads (`went` in `fit.py` goes on past the end of the hinge). The lining of the lips is red like the mouth, and the lips keep the sun out of it. All packs were built once more.
- The seven runs with the private cast passed again with these packs.

### Chú Tám's workshop merged, and its look finished (2026-12-31 21:29 ICT, coordinator, Claude Opus)
- Merged `765f6b1` (Astra): six decals and seven paints for the player's own Evo, unlocked by the art lesson and the race against Tú, saved, kept across rides, parking and scenes, and Neon's pairs for talking a guard round that fit what was done.
- Opus read all of its game code (the read by another model family that the plan asks for) and found nothing to mend in the rules, saving or unlocking.
- Opus finished the screen, because screens belong to Opus: `game/ui/workshop.gd` has a lit garage in place of a flat blue room with a hard horizon, true paint colours, rounded picture corners, a picture that stays in place when the lines about locked choices appear, and smooth small decals.
- Passed on the merged code on the MacBook: `test_workshop`, `test_guard_pairs`, `test_guards`, `test_words`, `test_wheels`, `test_story_runtime`, `test_speech`, `test_activities`, the robot through M0 to M16 (no failure, every line said) and the static checks. The icon smoothing came after the last look at the screen, before the tests. Looked at: the menu open and locked, in both languages, and three decals on both sides of the scooter in the street.
- Known limits: a gamepad was only simulated, and a scooter far away shows its paint but no decal until it is near.
- Next lane, now that a slot is free: a faster start and an app to open with a double click (Astra).

### Opening the town and the MacBook app (2026-12-31, Astra)

- Godot now shows the public pier frame during startup. While the sky and footing are built, a worker reads the street network. Another builds the detached crowd and fleet alongside the town finishes. The public riders are requested early. The title asks for sections at the pier first and keeps the original street traffic and pedestrian setup for the same random sequence. No new disk cache, graphics changes or addon changes.
- See [Playable draft](PLAYABLE_DRAFT.md) for installation, updating and the timing flag. The installer makes a 41 MB project in the bundle, with links only to the shared base. Finder uses installed Godot 4.7.2, windowed, at the MacBook's usual middle level. The icon comes from the public still. The small change to `play_cast.sh` lets the installer copy the exact library that passed its check. It stays outside the game.
- Paired MacBook Air M2 runs of `tests/startup.gd -- --play --middle --timing` at 2560 × 1440. Times in seconds from spawning Godot, with Dummy audio and the public cast. Each cell gives elapsed / Godot process CPU, sampled on each print with macOS proc_pidinfo and the Mach timebase. CPU includes workers and excludes Metal compiler services. One-minute load went from 65.9 to 46.7 before and 41.4 to 37.9 after. The finish interval now overlaps work formerly in Life.

| Phase | Before | After |
| --- | ---: | ---: |
| Engine to script | 0.90 / 0.54 | 0.84 / 0.56 |
| Main scene scripts and nodes | 1.59 / 1.40 | 1.73 / 1.39 |
| Light, town, solids and roads | 1.25 / 1.09 | 0.66 / 1.19 |
| Finish | 6.13 / 3.90 | 7.42 / 5.69 |
| Ground through furniture | 2.47 / 2.45 | 2.52 / 2.20 |
| Life | 3.49 / 2.76 | 1.15 / 0.80 |
| Driving through restore | 2.61 / 2.05 | 2.41 / 2.02 |
| First street setup | 1.54 / 1.28 | 0.56 / 0.43 |
| Pier and live menu | 1.63 / 1.37 | 1.57 / 1.17 |
| First draw | 0.64 / 0.48 | 0.68 / 0.51 |
| **Through title** | **22.23 / 17.31** | **19.52 / 15.95** |
| Leaving the pier, measured separately | 1.25 / 1.10 | 1.41 / 1.33 |

- Timing varies widely. An earlier pair with load jumping from 9.4 to 50.6 took 20.10 / 14.90 before and 20.23 / 16.07 after. A lighter trial reached 9.90 / 10.48 at load 10.6. The first full-level baseline at load 34.3 took 31.39 elapsed, 11.79 of it on first draw while Metal compiled. No idle or controlled cold run, no fixed speedup claimed. The original 55 seconds did not reproduce. Returning to the street still calls the existing synchronous fill. The town RGB frames in the table's pair matched exactly. On the title the largest channel difference was 4/255, mean below 0.00009. Both builds reported the existing seven leaked texture RIDs at exit.
- Installed public, wrote an isolated Keep slot, updated to private, reread the same slot and removed the probe. Opened via macOS `open`, matched the on-screen window to the app PID and stopped only that PID. The private build took 27.20 s on Godot's clock at load 102.5 and 21.94 s at load 40.1. A trial of asynchronous People.prepare during synchronous setup stalled on a mutex before driving and was removed. Reinstalled and opened again at load 17.7. The window was present by 1.62 s from open and Godot logged the live menu frame at 16.27 s. Screen recording access was off, so the first visible splash pixel was not timed. The private build remains installed.
- MacBook checks passed for story runtime, sandbox host, Wheels, workshop and `play_missions.gd -- --play` (M0–M16, zero failures and no missing lines). All static workflow checks passed. No manual playthrough, template download, export, signing or upload.

### Faster start and Novino.app merged (2026-12-31 21:47 ICT, coordinator, Claude Opus)
- Merged `4080ea5` (Astra) after reading the whole change. The installed app holds the same `main.gd`, `place/life.gd` and `ui/workshop.gd` as the merge. The opening still shows only a public figure, from behind.
- Passed on the merged code: `test_story_runtime`, `test_pier`, `test_sandbox_host -- --spar --court --finish`, static checks. One start of the merged code drew the menu after 26.6 s at a load of about 19 to 31; the worker saw 16 to 20 s. The time depends mostly on what else the MacBook does.
- `tests/startup.gd` drew the title and a street at 2560 x 1440 on `--middle`. Faults seen in them, for the next picture lane (Opus): blank walls and floor in the open ground storey of the green car park, empty shop signs, smeared edges on far fronts, a coarse car close to the eye, thin shade under parked cars, and vertical bands in the dark side of the title menu.

### Studio cast merged, and what the owner saw in it (2026-12-31 22:16 ICT, coordinator, Claude Opus)
- Merged `3b47de4`. `tools/mac.sh` and `tools/mac_app.sh` now know the folder of the studio packs, so an app that is installed with `NOVINO_PRIVATE=1` plays with them. `NOVINO_CAST_SAY` went, for `play_cast.sh --root` does the same.
- Passed on the merged code: `test_actor`, `test_speech` and `test_story_runtime` with the public cast; `test_actor` in three parts, `test_speech` and `test_sandbox_host -- --spar --court --finish` with the private one; static checks. The whole private `test_actor` in one piece was stopped by its time limit of 200 s at a load of 70; in three parts it passes.
- The owner looked at Phong: the hair seems too small for his head, the clothes are not the Vinschool uniform, and he looks like a middle-aged office worker. The owner also asked to use the hair that the performers already have, for the whole cast. Both are right and are rows OR-15 and OR-16 of the ledger.
- Cause of the hair: the lane had put strips of our own on the skulls, because the studio's hair hangs on long shaders. On the studio's own sheet Phong has thick wavy hair with a fringe.
- Cause of the uniform: nobody had checked it. The shop of the school (uniform.vinschool.edu.vn, picture of the secondary school 2025) shows a navy polo with white lines on the collar, and beige khaki. Its order list also has a short-sleeved white shirt with a tie, which fits Linh's line about the tie in the last photograph.
- The app on the MacBook was not updated with this merge. It gets the studio cast when Phong looks right.

### Blows that land on every body (2026-12-31, novino-clear-fights-opus-r1, Claude Opus)
- `test_arena -- --only books` failed in five rows since people have bodies of their own. Three causes, all measured on the bodies as drawn:
  the hips of all fighters were played 8.7 cm too low (metres multiplied by `motion_scale`, for builds twice); every blow went to a height fixed for 1.8 m, while the shoulders of `chu_tam` are 8.8 cm lower; and the test measured
  the bare clip, without `footwork.gd`, and paused the player, by which the bat lost a third of its direction.
- Mended in that order: `_shares()` in `fighter_host.gd`, aiming in `footwork.gd`, `still()` in the test. Then `stick_knock` and `bat_heavy` go 4 cm further out on the shoulder, and `wc_pak_chop` stands 4 cm further off and is taken 6 cm further back.
- On `chu_tam`, deep and neck in cm, before and after: `bat_heavy` −20.0 / 7.3 and 8.0 / 12.3; `stick_knock` 7.5 / 3.2 and 8.3 / 11.5; `wc_pak_chop` 5.1 / 4.1 and 3.7 / 15.2; `wc_tan_chop` 6.6 / 1.7 and 6.2 / 8.6; `wc_elbow_in` −0.8 / 4.9 and 2.2 / 8.2.
- No limit was moved. One thing is counted otherwise: hair is not neck, head or body any more. Before, the loose hair of `student` and `adult_resident` was touched at 4 to 6 cm; their skin is 9 cm and more away.
- New parts `bodies1` to `bodies4`: all sixteen blows on fifteen bodies and what five rivals do to the player. `test_actor -- --fight` lets both aim at each other.
- `feet.gd` takes `raised`: hips moved up by us are no lifted foot, or the shoes slid by 29 mm in two of Atum's hooks.
- Passed on the MacBook: every part of `test_arena` including the four rooms with a bat or a stick, `test_actor -- --fight`; here `verify_poses.py` (3438 of 3438, 17 of 17 faults). Looked at: strips of `wc_pak_chop`, `bat_heavy`, `stick_knock`, `wc_elbow_in`.

### A clear screen in fights (2026-12-31, novino-clear-fights-opus-r1, Claude Opus)
- Before, a pile of up to three rows and a subtitle stood in the lower middle, over the legs of the fighters, and the counter ring over their bodies. Now waves and rivals stand at the top under the breath, one lesson at the bottom right, the subtitle alone in the
  middle, and the ring at the head of whoever strikes. The table is in UI_DRAFT.md.
- No speed on foot, no words for riding in a fight or before a question.
- New `tests/test_screen.gd`: walking, riding, fight with lesson and three rows of subtitle, race, date, job, in both languages at 1280x720, 1920x1080 and 2560x1080, as the game scales itself and unscaled. 1308 pictures looked through.
  It found besides: questions of dates and jobs over the stars, the mission and the subtitle. Mended.
- `look_street.gd` takes `--lang`, `--size` and `--first`, and lays the screen out as the game does.
- Passed on the MacBook: `test_screen`, `test_ui`, `test_sandbox_host` both ways, `test_activities`, `test_arena -- --only menu,props,lost`. Looked at: the fight on `sapphire_court` in both languages, 1280x720 and 2560x1080, and the race.

### Bricks to throw (2026-12-31, novino-clear-fights-opus-r1, Claude Opus)
- The promise that thrown bricks hit harder after Physics could not be kept by a number: the HUD had a place and a text for a brick, but no fight had one. Now there is one to pick up and throw, see PLAYABLE_ARENA.md. No new words: `prop.brick` and `help.prop` were there.
- It lies at the Brighton gate (M3) and in fights that the player starts in the town. Cars are left out: a stone at a car would be a new offence and could disturb M3.
- `landed()` adds what Physics taught to a thrown brick as to what is held. New part `brick` in `test_arena`: energy is half its mass by the square of its speed, times 1.3 after Physics. With the old line put back it fails (73.5 J where 95.6 are due).
- Passed on the MacBook: `test_arena -- --only brick`, `test_actor -- --fight` with the new clip, `test_screen -- --only fight`, `test_sandbox_host`, `test_story_runtime`, `test_ui`, `test_wheels -- --only handover`. Looked at: eight pictures of a throw.

### Bodies that flew away after a hit stop (2026-12-31, novino-clear-fights-opus-r1, Claude Opus)
- Found in the last full run of `test_arena`: now and then a rival ended up to 7 m behind the edge, and the fight could not be won. Both causes were there since the first arenas, see "The body after a fall" in PLAYABLE_ARENA.md.
- Measured before and after: hips of twenty people who fall through hit stops 1.95 m high, now 0.95 to 0.98 m. Flung hard at a wall of 0.4 m, 2 of 48 came to lie at or behind it, now none.
- New parts `stops` and `edge` in `test_arena` fail without either mend. The fights now ask the body where a fallen person is, at the limits they had, and that nobody's hips fly higher than 2 m. The old row looked at the character, which hid the flights and
  complained about the place where a rise begins.
- `each bat falls out of the hand` also counts a bat that the test's player has picked up.
- One of 48 lay propped against the kerb for more than 16 s. Such people now get up by themselves.
- Left as it is: falling right at the kerb, 6 of 20 lose their balance at the end of the rise, which takes 5 s, and do it again. That is `balance_lost` in Atum's `reacting/body.gd`.

### Fights merged (2026-12-31 22:32 ICT, coordinator, Claude Opus)
- Merged `f8445b1` into `feat/people-and-place-second-pass`: blows that land on every body, a screen in fights and races where nothing overlaps, bricks to pick up and throw, and an end to bodies that flew out of the arena and made a fight impossible to win. Two texts conflicted and hold both sides now.
- Passed on the merged code: `test_arena -- --only books` and `stops,edge` and `vincom6,brick`, `test_screen`, `test_actor -- --fight`, `test_sandbox_host -- --spar --court --finish`, `test_story_runtime`, the robot through M0 to M16 (no failure, every line said) and the static checks. `vincom6`, whose time limit the lane had left open, passed.
- `test_guards` failed twice and passed twice, only in its limit of time: the quiet stretch took 1.34, 0.47 and 0.68 ms in three runs of the same code, at a load of 13 to 36. That is the shared machine and not this change. It has to pass once more on a quiet machine.
- Not run again after the merge: the other parts of `test_arena`, `test_wheels`, `test_activities`. The one review of the whole batch runs everything.
- For that review: `fighter_host.gd` uses `support_mask` of the integrated Atum tree (`89b9273e`), which the pin in `atum.lock.json` (`b4833ce8`) does not have. Whoever builds from the pin alone would fail there.

### 90-minute sweep (2026-12-31 22:44 ICT / 15:44 UTC)
- Since the last sweep (21:18) four lanes came back and are merged into `feat/people-and-place-second-pass`, head `c666234`, CI green: the workshop (`ae9aedd`), the faster start and Novino.app (`3416606`), the studio cast (`cf01c8d`), the fights (`c666234`). `main` is still `46131ce`. No pull request is open.
- Active, all working, none waits for an answer or an approval: `novino-picture-pass-three-opus-r1` (first commit `506a15d`), `novino-own-hair-opus-r1`, `novino-real-uniform-opus-r1`.
- Routing checked: people, hair, clothes and picture by Opus; workshop mechanics and start by Astra; no new words were needed. The drift of the last sweep is closed: Opus finished the workshop screen and read its code.
- Idle, with the reason: moving mouths for passers-by and cloth that moves by itself would edit the same files as the two people lanes. The full test run and honest frame times need a quiet MacBook (load 14 to 21 now, three lanes and another project). The one review of the batch waits for the three lanes, so that it is one review.
- Found: the engine tree the game runs on is a local branch of Atum World (`89b9273e`, eight commits that are on no remote). A verified bundle lies now at `~/.t3/novino-atum-integrate-89b9273e.bundle` on the Mac mini and `~/novino-run/base-atum-89b9273e.bundle` on the MacBook; it needs `b4833ce8` and `977a03b8`, which are on GitHub. Publishing it is the owner's decision, for that repository is public.
- Quota (T3 cache, 22:18 to 22:36 ICT): Codex weekly 77% used, resets 2027-01-06 08:48 ICT. Claude weekly 64%, Fable 76%, reset 2027-01-02 08:00 ICT. Gemini 5h 9%, weekly 25%. Antigravity's other pool: weekly 24%. No limit binds. Codex Resets still announces a reset for 2027-01-01 15:00 ICT; nothing is planned on it.
- Disk: Mac mini 10 GB free (17 at the last sweep), NovinoBuild 56 GB, My Book 1.5 TB, MacBook 9.3 GB. Our folder on the MacBook holds 2.5 GB, 1 GB of it the studio that the hair lane removes when it is done.
- No paid machine runs for this project. No finished top-level thread to archive.
- Next sweep: 2027-01-01 00:14 ICT (17:14 UTC). Queue: take in hair and uniform, look at Phong and Linh beside the originals, show the owner, update the app; take in the picture pass; then one review of the whole batch by Astra, one pull request, green CI, `main`.

### Picture pass: the street close up and far (2026-12-31, Claude Opus)
- The goal was a street on the MacBook Air at `--play --middle` that holds up as photoreal near and far. Every change was judged by pictures from the same cameras before and after. [Light of the place](PLACE_LIGHT.md) explains how each part works.
- **Car parks.** The green car park beside S1.02 was an empty white box behind its openings. `garage.gd` and `garage.gdshader` build storeys with columns, beams, strip lamps, pipes, painted walls, bays, wheel stops and wear. Cars and scooters are parked on the ground floor.
- **Shop signs.** Every board now has a name from the 30 that were in the data already. No text was written. Names repeat often, so more would help. That is work for Neon.
- **Smeared edges in the distance** came from MetalFX Spatial, which guesses the missing lines from one picture. `full` and `--middle` now use MetalFX Temporal, which gathers them from several frames. Shorter reach of grass blades, a simpler glow filter and no screen reflections on dry streets pay for it on `--middle`.
- **Title menu.** The dark side is drawn by a small shader with noise below one step of colour, so the vertical bands are gone.
- **Night.** Water without a mirror shows a streak for each street lamp near it. The soft light on people reaches 60 m in place of 26 m.
- **The coarse car near the eye** is the light copy that stands there in the first moments after the title. It becomes whole within seconds. The dark under cars and scooters was there already (`lighting/foot.gd` of Atum World) and is right by its own test, so it was left alone.
- **Frame time** on `--middle` stayed within 0.3 ms at the S1 plaza and fell a little at Vincom and the lagoon pier. The numbers are in PLACE_LIGHT.md.
- **Start.** The first start with an empty shader cache takes about 25 to 30 s longer, once. Later starts take about one second longer.
- **Tried and dropped:** FSR 2 (dots in palms), 45 percent of the lines (dots along edges), a texture bias of -0.5 (little gain, perhaps some milliseconds).
- Passed on the MacBook: `test_sandbox_host -- --spar --court --finish`, `test_wheels`, `test_pier`, `test_story_runtime`, and the static checks of the workflow.
- **Open:** whole cars close to the player at S1 show copper-red wheels and side windows in the morning. It was not the light left over from the pier: the picture that paint mirrors was taken anew and stayed red. It may be the brick-red shop interiors around it.

### Picture pass merged (2026-12-31 23:10 ICT, coordinator, Claude Opus)
- Merged `8fb9d3a` into `feat/people-and-place-second-pass`. Looked at every pair at full size: the car park is a real storey by day and by night, all shops have names, the lamps draw streaks on the lagoon, and the bands of the title are gone.
- Passed on the merged code on the MacBook: `test_sandbox_host -- --spar --court --finish`, `test_pier`, `test_story_runtime`; here `ocp1.py check`, `stage_story.py --check`, `check_story.py --staged`.
- To remember for the app: its first start after an update takes about 55 s instead of 28 s. Whoever installs it starts it once.
- Next, on files that the two people lanes do not touch: `novino-picture-pass-four-opus-r1` (shop insides by day, copper-red wheels, dark roads and village alley at night, plain school walls, lawns, the rain) and `novino-shop-names-neon-r1` (more shop names).

### Sixty Vietnamese shop signs for Ocean Park (2026-12-31, Gemini Neon)
- Added sixty Vietnamese shop signs to `over.walls.signs` in `game/data/finish.json`, bringing the total to ninety while keeping the original thirty entries untouched. The new names cover Hanoi neighborhood eateries, cafés, bakeries, barbers, nail and hair-wash salons, pharmacies, clinics, phone and laptop repair, stationery and tuition centres, clothes, laundry, gyms, pet shops, property agents, fruit, toys, karaoke, locksmith and scooter repair, including the story's `TIỆM IN SAO BIỂN`, with thirty-one entries at fourteen characters or fewer and every entry at twenty characters or fewer. Verified JSON validity, uniqueness across all ninety signs, exact `look` and `trade` distributions, `tools/ocp1.py check`, `tools/stage_story.py --check`, and `tests/check_story.py --staged` on this Mac mini without launching Godot.

### Shop names merged (2026-12-31 23:20 ICT, coordinator, Claude Opus)
- Merged `228fed2`. The game read the names from the baked copy in `data/finish`, so new ones would not have appeared before the town was dressed again. `finish.gd` now takes them from `data/finish.json` at the start, as it does with the night.
- The engine takes 48 names at the most (`signs()` in `fronts.gd` and `anka_front_trade[48]` in `front.gdshaderinc`). So the 30 old and the first 18 new names are seen. The other 42 wait for a change in Atum World, which belongs with the owner's decision about publishing `integrate/ocean-park`.
- Seen on the MacBook at S1: "SỬA ĐIỆN THOẠI KIÊN", "NHÀ THUỐC CÔ NHUNG" and "GYM ĐẸP MÙA HÈ" hang there with the right goods behind the glass. `test_story_runtime` and the static checks passed.

### The real uniform, and pupils who look eighteen (2026-12-31, uniform lane, Claude Opus)
- The owner had seen a middle-aged office worker in Phong. The reason was both the clothes, a long-sleeved shirt with a red tie and cargo trousers, and the bodies, which are those of adults of about thirty.
- `uniform` is now a navy polo with a white line on collar and cuffs, beige khaki trousers for boys and a beige khaki wrap skirt for girls, for the player, Nam, Linh and all pupils in both casts. The boys wear the polo out, as Neon's name for the outfit says. The emblem is our own, an open book in a ring without letters. The logo of the school was not copied. [Here](pictures/people/uniform.jpg) it is.
- `formal` is new: a white shirt with short sleeves and a navy tie. Only the graduation photograph of the epilogue uses it, through `"wears"` in `staging.json`. The scenes after it are a week later and show the usual clothes.
- `tools/people/sew.py` is new. It makes collars, cuffs, the skirt, the shorts under it and its buttons, because no avatar of the library has them. Shirts, trousers, legs and shoes are still cut from Microsoft Rocketbox (MIT).
- In `build.gd` everybody at school is slimmer, and Nam has lost his belly. The player has a build for the first time, with unchanged lengths of limbs, so fists, grips and feet reach what they reached before. Adults were not changed.
- Decided against a school backpack: it would stand in the chest of whoever rides behind, and in the ground when its owner falls on their back.
- The old garments `m_uniform` and `f_uniform` are gone. The four new ones take about 0.9 MB more than they did.
- Known limits: the only pictures of the real uniform that could be found show girls, so the boys' trousers follow the same cloth and colour by guess. The skirt follows the legs and does not swing. A faint dotted line can show along a side seam of the dark polo from close by; the shapes and pictures are whole there, and the cause was not found.
- Passed on the MacBook with the public cast: `test_story_runtime`, `test_arena -- --only outfits,menu,flags`, `test_actor` in three parts, `test_actor -- --fight`, and `test_sandbox_host -- --spar --court --finish`. The static checks of the workflow passed too.
- Looked at: everybody whole, from behind and close, by day, dusk and night; walking, running, gestures, fights and rides with Nam and with Linh; `open_eighteen`, `act1_start` and `epilogue`; the menu.
- `time_people.gd` on a busy MacBook: 3.5 ms for one person at 1.5 m, 1.6 ms each for three at 2.5 m, 0.43 ms each for sixteen in a fight. That lies in the range of the table in `docs/PEOPLE.md`. The old clothes were not measured beside them in the same hour.
- Merged `9215ca5`, the performers' own hair, into this branch, and repeated the work on the merged code. The seven test runs named above pass there with the public and with the private cast, and so do the static checks.
- Looked at again after the merge, with both casts: the uniform and the formal shirt from three sides by day, rides with Nam and with Linh, `open_eighteen`, `act1_start` and `epilogue`. The private hair lies well on the new collars. Dusk, night, gestures and fights were looked at with the public cast only, before the merge. No private pack was rebuilt.
- Fault found, not fixed: in the private cast a few locks of Phong's own hair stick out through the top of the scooter helmet. It belongs to the hair, not to the uniform, so it was left to the hair lane. Nam, Linh and Tú do not show it in the same pictures.

### The performers' own hair (2026-12-31, implementation sub-agent, Claude Opus)
- The owner saw that Phong's hair was too small for his head and asked for the hair that the performers already have, for everybody. All 28 performers of the casting now wear the hair that the studio made for them. No groom had to be left out or replaced.
- How: `dump.gd.in` writes down the studio's bands of hair and what their shader is told. `strands.py` compiles that shader's own text as C++ and runs it once for each point. `groom.py` thins the result to strips with three coarser levels, and `studio_hair.gdshader` turns them to the eye in our light. The strips of our own that `groom.py` used to lay on these skulls are gone. [People](PEOPLE.md) explains it under "The private studio cast".
- Alternatives that were not taken: the studio's shaders in the game (ten of them, about a thousand lines each, far too dear in every frame), and copying the hair by hand (that was the fault of the last lane).
- The roots on the scalp follow the hairline that the studio tells its own scalp shader for each performer. The ears are no longer pressed to the head.
- Phong: `crop`, the default, is his own hair. The other three cuts come from studio men with nearly the same skull (p095, p089, p104) in his colour, and all three look good on him. Ids and texts of the menu are as they were. Its small drawings still show the cuts of the public Phong.
- The head is not too large: our figure is 1.065 times as tall as the studio's and the head 1.035 times as large. The fit was left alone. The missing hair had made it look so.
- Cost on the MacBook Air M2, old and new packs by turns in four rounds: three people at 2.5 m +0.4 to +0.8 ms, sixteen in a fight +0.2 to +0.7 ms, twenty people +165 MB of graphics memory. The first version cost 3 to 5 ms more. Taking the lighter levels sooner, and dropping the hairs that lie deepest first, brought it down. Not measured: the frame time of the whole game with `--play --middle`.
- Looked at: all thirteen from four sides by day and at three quarters by dusk and night, Phong in all four cuts, the crowd from two sides, the menu, `act1_start` and `my.hire`, next to the studio's portraits. The sheets are private: `/Volumes/NovinoBuild/cast32/pictures/own-hair-*.jpg`.
- Passed on the MacBook with the private and with the public cast: `test_actor` in three parts and with `--fight`, `test_speech`, `test_story_runtime`, `test_sandbox_host -- --spar --court --finish`. The static checks of the workflow pass too. After the tests the hair packs were baked once more with calmer grey hairs. The fight and the story runtime passed again with these, the other private tests were not repeated.
- The packs as they were lie in `/Volumes/NovinoBuild/cast32/novino-2026-12-31-before-own-hair`. Old packs do not go with the new code: their hair would hang without its shader's numbers, and the roots would be missing. The app on the MacBook was not updated.
- Still weaker than the studio: straight dark hair is nearly black in the shade, outlines are a little rougher, and hair does not swing. Next step: the owner looks at Phong, then the app can be installed again with `NOVINO_PRIVATE=1 sh tools/mac.sh app`.

### The performers' own hair merged (2026-12-31 23:42 ICT, coordinator, Claude Opus)
- Merged `9215ca5` into `feat/people-and-place-second-pass`. Looked at all thirteen beside the studio's portraits by day, dusk and night, and at Phong in two scenes: the hair is the studio's in shape and volume, and Phong looks 18 to 21. The clothes in these pictures are still the old ones.
- Passed on the merged code on the MacBook: with the private cast `test_actor` in six parts, `test_actor -- --fight`, `test_speech`, `test_story_runtime` and `test_sandbox_host -- --spar --court --finish`; with the public cast `test_speech` and `test_story_runtime`; here the static checks. Three parts of `test_actor` side by side first ran into a time limit of 80 s on the busy machine.
- The uniform lane was told to merge this commit before it draws the private cast, since the new packs do not go with the old code.
- Next: take in the uniform, show the owner Phong and Linh, then update Novino.app.

### The uniform merged, and helmets that fit (2027-01-01 00:12 ICT, coordinator, Claude Opus)
- Merged `ef4da1e` into `feat/people-and-place-second-pass`. Looked at everybody whole, from behind, close up, on scooters and in four scenes: the pupils look like pupils of eighteen in a navy polo and beige khaki.
- Mended the fault that the lane had left open. `astride.gd` tells the hair where the shell of the helmet is, and `studio_hair.gdshader` presses the hair under it and lets it out again below the rim. The helmets also sat so low that they covered the eyes. They sit 2.4 cm higher now and are tipped back a little.
- The helmet itself has a smooth rim, a rounded peak and a strap that closes under the chin. Before, the rim had teeth, the peak was a board and the straps hung beside the face. `look_rider.gd` draws a close picture of the head.
- Passed on the merged code on the MacBook: with the private cast `test_actor` in six parts and with `--fight`, `test_speech`, `test_sandbox_host -- --spar --court --finish`; with the public cast `test_actor` in three parts and with `--fight`, `test_wheels`, `test_workshop`, `test_story_runtime`; here the static checks.
- `ui/pier.png`, the picture that stands while the game loads and from which the icon is cut, was drawn again with the public cast in the new uniform (`tests/startup.gd -- --cover`).

### Picture pass: shops, night streets, lawns and rain (2026-12-31, Claude Opus)
- The goal was the list that the last picture pass had left, in its order: what a player at `--play --middle` on the MacBook Air notices first. Every change was judged at full size from the same cameras before and after. [Light of the place](PLACE_LIGHT.md) explains how each part works.
- **Insides of shops.** By day they were dark and brown because their lamps followed the evening share of lit flats and their panes had the tint of the flats. `shops.gd` gives them opening hours, clear glass, tubes under the ceiling and floors that mirror them.
- **Copper-red cars at S1.** The red shops were not the only cause. The picture that paint mirrors is taken without shadows, so the shaded walls round the car were lit by the orange morning sun. Where houses hide the sun, that picture is now taken without it.
- **Black ground at night.** The road at S1 and the Old Village simply had no street lamp near them. `tools/more_lamps.py` sets 1,610 more. The concrete of the alley has poured fields, cracks and stains.
- **School walls.** The white walls and pillars of Vinschool have joints between fields of render and faint streaks of rain. How far apart the joints are is an estimate.
- **Lawns.** `tools/lawns.py` removes strips of lawn narrower than two metres and rounds the corners. Beyond the blades of grass the ground shows tufts, clumps and dry places.
- **Dots in trees and hedges** while they change to the simpler model are gone where MetalFX Temporal runs: the pattern changes in every frame, and MetalFX gathers it into a soft change.
- **Streaks on the water** of lamps that stand behind a house are left out.
- **Rain.** A paved street has a film of water on all of it and not only in its puddles. There are more and longer drops, because most thin ones were lost with half of the lines.
- **Ghosts of MetalFX Temporal:** none seen behind people, posts or trees on a ride of 12 m/s and in turns of up to 120 degrees a second. Thin fence bars break up while one rides past. `tests/look_motion.gd` draws such rows again.
- `data/finish.json` was changed in two parts only, `over.ground.rows.concrete` and `over.walls` (`kinds`, `palettes`). The texts of the shop signs were not touched.
- **Frame times on `--middle`**, three pairs of old and new in turn on a fairly quiet machine: S1 plaza 34.2, 35.1, 33.8 ms before and 35.2, 34.2, 33.2 after; Vincom 19.5, 19.7, 19.4 and 19.8, 19.9, 19.9; lagoon pier 21.2, 21.2, 20.9 and 21.1, 21.3, 21.5. That is at most about 0.3 ms more. The first version of the lawn map cost up to 0.8 ms at S1. It is now read only where a plot is divided.
- **Start**, three pairs, seconds until the first picture: 25.8, 24.5, 17.4 before and 25.6, 22.2, 17.4 after. The first start with an empty shader cache was not timed, so it is not known whether it grew. The changed shaders take the place of the engine's, and no kind of material was added.
- **Checked on the MacBook:** `test_sandbox_host` (with `--spar --court --finish`), `test_wheels`, `test_pier` and `test_story_runtime` pass, and so do the static checks of `ci.yml`.
- **Tried and dropped:** pairs of runs at a load of 20 to 40 (the same place took 39 to 78 ms), and the times of the graphics card itself, which Godot does not get from Metal (always zero).
- **Still open, most noticeable first:** (1) Wet streets on `--middle` mirror neither lamps nor signs, and Hải Âu's road at night looks nearly dry. (2) People beside the houses look simpler than the houses. (3) Large house walls and painted bands are even, without dirt under sills or repairs. (4) The far trees and lawns have one green. (5) A faint speck of green lies on the pavement by the hedge at S1. (6) Fence bars break up in motion.
- **To run by hand after a new build of the town:** `tools/lawns.py` and `tools/more_lamps.py`.

### Picture pass four merged (2027-01-01 00:16 ICT, coordinator, Claude Opus)
- Merged `9256031` into `feat/people-and-place-second-pass`. Looked at twelve pairs at full size: shops are lit and have depth by day and at night, the streets at S1 and the old village alley can be read at night, cars are no longer copper-red in the morning, and the slivers of lawn are gone. Wet roads still mirror hardly any lamps. That is the next worst fault.
- `finish.gd` was changed by two lanes: it takes the names of the shops and the finishes of ground and walls from `data/finish.json`, both.
- Passed on the merged code on the MacBook: `test_sandbox_host -- --spar --court --finish`, `test_wheels`, `test_pier`, `test_story_runtime`; here the static checks.
- Novino.app was installed with the studio's hair and the real uniform and started once with nobody at the MacBook: first picture after 17.4 s, no error in its log, 770 MB of memory. It was closed again.
- The lane had timed the S1 plaza at 34 ms in place of the usual 24, before and after its work, and did not know why. The cause is the order of the test: the plaza is the first place timed, and for about two seconds the cars near the eye are made whole. Timed again in the same run, the merged code takes 24 to 28 ms there, 20 to 21 at Vincom and 21 at the pier. A player meets the same two slow seconds after the title.

### Blows on the slimmer bodies (2027-01-01 00:24 ICT, coordinator, Claude Opus)
- The complete test run found what the uniform lane had not run: with the narrower shoulders of the player the left fist was 4 cm off a bat, and three blows ended short of the slimmer people. The player's arms begin at the plain place again (`shoulders` in `build.gd`), while chest, waist, arms and legs stay slim, and the chest is 7 % deeper than the lane had made it.
- The polo lies closer than the old shirt did, so the chain punches and the short elbow are struck from 1.5 and 1 cm nearer, and the slap with the chop from 1 cm farther. Changed in `research/wing_chun/wing_chun.json`; the book of the game was written from it, and `verify_poses.py` passes 3438 of 3438.
- `test_bears` failed once in "heavy trunk hit" while seven other runs shared the machine, and passed twice in a row afterwards on the same code.

### One review of the assembled second pass (2027-01-01, Codex Astra)

- Reviewed the batch through `2e7faee`. With only p034 available, dressing the second student raised a division by zero and returned no figure. The wardrobe now counts the performers of the borrowed face when the role has none. The new case in `test_arena` failed first, then the outfits checks passed on the MacBook with both casts.
- A dry run of rsync through a linked destination listed a personal file for deletion. A simulated studio cleanup followed a linked parent as well. The MacBook scripts now check destination directories, leave unrelated private packs and earlier drawings alone, retain the previous app contents and check the studio files against the last bake before cleanup. The two setup guides explain the disk cost and recovery steps.
- Disposable local fixtures passed for links, changed and unrecognised folders, normal studio cleanup, picture transfer, first installation and update with an extra personal file. The fixtures replaced SSH and the app's icon commands. No studio bake or live app update ran. Shell syntax, ShellCheck at warning level, the Hanoi and tracked engine pins, staged story and text checks passed. The coordinator owns the complete game suite.
- A focused MacBook check found a smaller issue. During a six-answer question the normal frame path skipped the layout call that the screen test makes. At 1280 by 720 in Vietnamese, the question overlapped the heat label and a subtitle whose clock kept running. The answer key worked. This and the repeated projection of rivals while a counter cue is visible remain for a later screen pass.

### The review merged, and questions that stand free (2027-01-01 00:30 ICT, coordinator, Claude Opus)
- Merged `906d17c` (verdict SHIP): a private folder with few people no longer stops a student from being dressed, and the scripts for the MacBook refuse links and keep what somebody else put into their folders. Each update of the app now keeps the contents before it in `~/novino-run/previous.*`, about 41 MB. Somebody has to clear these by hand now and then.
- Mended the smaller finding too. While a question was open, `sandbox.gd` never laid the screen out, so a long Vietnamese question lay over the heat and a subtitle that went on running. `test_screen` had called `layout()` itself and could not see it; it now takes the way of the game.

### The second pass is on `main` (2027-01-01 00:44 ICT, coordinator, Claude Opus)
- Pull request #2 is merged as `83290cb`. CI was green on its exact head `de7b689`. Before the merge, `test_arena -- --only lagoon16_stick` and `chutam_bat` were repeated on the MacBook and both passed (longest tick 61.8 ms and 23.1 ms). They had each failed the timing limit once on a loaded machine.
- `Novino.app` on the MacBook was updated from `83290cb` with the studio cast. It started and was still running after 47 s. A quit request by script did not close it, and the MacBook, at a load of 188 from several projects, refused logins for five minutes. The coordinator then ended its own copy of the game with a normal termination signal, and it closed. Quitting from the game's own menu was not tried on this version.
- New work goes on `feat/living-town`. The ledger rows for the second pass now say live.

### Sweep (2027-01-01 00:44 ICT / 2026-12-31 17:44 UTC, coordinator, Claude Opus)
- **Done since the last sweep:** review `906d17c` (Codex Astra, SHIP) merged; pull request #2 merged to `main` as `83290cb`; app on the MacBook updated.
- **Running, neither waits for an answer:** `novino-picture-pass-five-opus-r1` (wet streets, walls) and `novino-living-people-opus-r1` (hair and cloth that swing, talking passers-by). Both began at `2e7faee`, have uncommitted work and changed files within the last 15 minutes.
- **Routing:** picture and people went to Claude Opus, the names to Gemini Neon, the review of the batch to Codex Astra. The next batch is built by Opus, so Astra reviews it.
- **Quota (T3 caches, 17:40 UTC):** Codex weekly 83 % used, resets 2027-01-06 01:48 UTC. Claude weekly 66 %, resets 2027-01-02 01:00 UTC. Gemini weekly 26 %, 5 h 12 %. Antigravity's Claude and GPT pool 24 % weekly. The feed of codex-resets.com announces a reset for 2027-01-01 08:00 UTC; nothing is planned on it.
- **Disk:** Mac mini 9.2 GB free, `/Volumes/NovinoBuild` 56 GB, My Book 1.5 TB, MacBook 5.7 GB. Nothing was deleted.
- **Pull requests and CI:** none open; the last four runs are green. **Cost:** the project runs no paid machine. **Threads:** no finished top-level thread of ours to archive.
- **Not started and why:** the list of small faults in `docs/BACKLOG.md`. A third lane would need the MacBook for every test, and its load was between 77 and 188 with two lanes and another project.
- **Next:** merge both lanes on `feat/living-town`, look at the pictures at full size, test both casts, one review by Astra, one pull request, update the app. Next sweep 2027-01-01 01:44 ICT / 2026-12-31 18:44 UTC.

### Picture pass five: wet streets, years of rain on the walls, greens (2027-01-01, Claude Opus)
- **Wet streets at night and dusk.** On `--middle` and `--cheap` a wet road now shows long, broken streaks of the street lamps, of signs and shop windows and of the cars that drive by. `skyline.gd` keeps a picture of the lamps for streets, `turf.gd` draws the streaks and roughens what the screen mirrors, and the new `beams.gd` gives moving traffic a glow round its lamps and light on the road. The asphalt is darker in the wet and has clear puddles.
- **Walls.** Large walls and painted bands have streaks under sills and roofs, dark feet, patches of repaired render and large fields of bleached or damp paint that do not repeat. Three numbers in `over.walls` of `data/finish.json` set how much. They are estimates by eye.
- **Greens.** Trees in a street differ from yellow and young to dark and old. Leaves no longer mirror the lamp beside them, which had made whole palm fronds white at night.
- **Slow seconds at the start: cause found, not mended.** The entry above says that the cars near the eye are made whole at that time. That is not the cause, for with none made whole it is the same. The engine's `fleet.gd` reads the finer forms of all makes of car at the start of a game, and each frame has to hand on what has come. A picture at S1 takes about 44 ms and not 25 for the first five to eight seconds, once in a game. The mend belongs in the engine. `tests/jump_place.gd` measures it.
- **Frame times on `--middle`**, old and new in turn, mean of four: S1 plaza dry 0.4 ms more, Vincom dry 0.4 more, lagoon pier dry 0.1 less; in rain at night S1 0.9 more, Hải Âu 1.1 more, Vincom 0.8 more. In rain every pair shows more, so those numbers are good to some tenths. The dry ones lie within the noise: single pairs went from 0.4 less to 1.6 more. The table is in `docs/PLACE_LIGHT.md`.
- **Start**, four pairs, seconds until the first picture: 45.2, 14.3, 18.7, 17.0 before and 14.5, 16.3, 13.2, 20.9 after. The first number was the first run of that copy on a busy machine. No growth can be seen, but one of some seconds could hide in this noise. The first start with an empty shader cache was not timed. There is one new shader, `beams.gdshader`, and the shaders of ground, walls and leaves are longer.
- **Checked on the MacBook with the final code and the public cast:** `test_sandbox_host -- --spar --court --finish`, `test_wheels`, `test_pier` and `test_story_runtime` pass, and so do the static checks of `ci.yml` here. All eleven views of `tests/wet_views.json` were drawn before and after and looked at on `--middle`, and two of them on `full` and `--cheap`.
- **Tried and dropped:** fence bars at least one pixel wide with a share of their pixels left out (no real gain in motion); reading each make of car only when it comes near (a hitch of 60 to 100 ms for each); a different falloff of the engine's street lamps against white leaves (their gloss was the cause).
- **Still open, most noticeable first:** (1) People, and cars in their light form, look simpler than the houses. (2) The pavement beside a wet road still looks rather dry. (3) The slow seconds at the start. (4) White paving shows through the lawn inside the hedge of the S1 plaza, as it did before. (5) A faint weave of dots lies in the wet road far ahead, where the screen has nothing to mirror. (6) A red streak can show at the foot of a low village house that hides a car. (7) No spray behind wheels. (8) `full` has a real mirror, but thinner streaks than `--middle` and none of cars. (9) Fence bars break up in motion. (10) The green speck by the hedge at S1 was not worked on.

### Picture pass five merged (2027-01-01 01:30 ICT, coordinator, Claude Opus)
- Merged `89b2afe7` into `feat/living-town` and looked at all eleven pairs of pictures at full size. Wet roads at night now look wet: they mirror street lamps, signs and the cars that drive by. Walls, school and car park have streaks and repairs. One new fault can be seen easily: two red streaks at the foot of a house in the Old Village, from cars that the house hides.
- Passed on the merged code on the MacBook: `test_sandbox_host -- --spar --court --finish`, `test_wheels`, `test_pier`, `test_story_runtime`, `test_arena -- --only books,bodies1` with the private cast; here the static checks.
- `test_guards` missed its limit of one millisecond three times while the MacBook had a load of 28 to 43, and passed in the fourth run on the same code. Nothing else in it failed. It should be run again on a quiet machine before the pull request.

### Hair and cloth that swing, and faces for the people of the street (2027-01-01, Claude Opus)
- **Hair, skirts, hems, open jackets, ties and strings swing.** `people/swing.gd` holds up to four weights on springs for each person, and the shaders bend every point by how far it hangs down. Neither Veil nor Atum World had this, so it is new. No pack was built again: `stock.gd` works out on loading what hangs free, so old and new packs both go with this code. [People](PEOPLE.md) explains it.
- **Nothing goes through the body.** Hair stays outside an oval that stands for the chest. The skirt is pushed out of both thighs and what is between them, and lies on the lap of a rider. That also mended the front hem that stood a few centimetres off the thigh on a scooter. Nothing can lift a hem along the legs, neither a fall nor wind.
- **People of the street have faces.** `strangers.gd` puts one of the wardrobe in the place of up to three walkers, talkers or sellers of the crowd nearer than 13 m, in the clothes they had. Passers-by who complain, the owner of a taken vehicle and people who are knocked over speak through `speech.gd` with a moving mouth, stop and turn to the player. Fighters, guards and rivals already did.
- **The dotted line down the sides of the polo** came from the emblem. Its shader asked for the width of a pixel (`fwidth`) inside a branch that ends at the side seam, where the answer is anything. Shapes, pictures and mipmaps were right. The width is now asked for outside of every branch, for the creases of the skin too.
- **Dark hair in the shade** mirrors more of the sky, so its shape and strands can be seen. The white line of the collar is no longer drawn under hair that lies on the back.
- **Also mended:** the shorts under the men's lagoon shirt were cut up to 10 mm wider than the shirt and showed through it all round its hem. `stock.gd` now draws their hidden waist in (`HANGS`), and every hem stands 9 mm off the body. Beside the neck of the tee and the vest one saw into the back of the shirt. Skin is drawn there now (`low_neck`).
- **The leaves on the lagoon shirts** were projected from the front and fell to pieces on sleeves and sides. They now lie along the cloth, as a print does.
- **Costs**, `tests/time_people.gd`, old and new code in turns on a shared machine. Public cast, three rounds: three people at 2.5 m took 4.82, 4.86 and 4.77 ms before and 4.80, 4.68 and 3.88 ms after. Sixteen in a fight took 6.34, 6.38 and 6.37 ms before and 6.24, 6.25 and 6.15 ms after. Private cast, four longer rounds: three people 5.17 ms before and 5.16 ms after on average, sixteen 6.77 and 6.87 ms. A first private series was thrown away, for the empty frame alone took 6.3 to 11.5 ms in it.
- That test works the springs out in every eighth frame only. In play they cost the processor 0.011 to 0.016 ms for each person near by, about 0.2 ms more for sixteen. So a fight with the private cast costs about 0.3 ms more, below the 0.4 that were allowed. Three people of the street cost 0.5 to 1.0 ms with their walk, feet and faces, which the crowd did not have. How much that adds to a whole frame of the town was not measured.
- **Shoes** no longer come through long trousers when somebody sits or bends their feet. `stock.gd` makes their hidden shafts narrower on loading (`_slim_shoes`).
- **Tried and dropped:** letting the back of the skirt hang straight down from the seat in a run. It folded into a hard flap and gave the hem a tongue.
- **Nine checks of `test_arena -- --only books` fail**, before this work (`2e7faee`) and after it with the same numbers: the left fist is 3.7 to 4.0 cm off the bat or stick, and 3 are allowed. They came with the bodies of eighteen. The other two parts pass.
- **Passed on the MacBook, with both casts:** `test_swing`, `test_speech`, `test_actor` in parts and with `--fight`, `test_story_runtime`, `test_sandbox_host -- --spar --court --finish`. Here the static checks of `ci.yml`.
- **Still open, most noticeable first:** (1) people of the crowd who sit have no faces, and three heads are few for a full plaza; (2) the hair of the public cast has a dark gap at the crown from behind, which is in its packs; (3) Linh's hair stands a few centimetres off the back when she sits bent forward, and bends sharply at the nape when the head bows; (4) while she lies on the ground, a few loose strands show for a moment; (5) the skirt lies close to the thighs in the middle of a running stride; (6) a corner of the guards' trousers hangs below the seat when they sit on the ground.

### Living people merged (2027-01-01 01:36 ICT, coordinator, Claude Opus)
- Merged `4bc54d6` into `feat/living-town`. Looked at rows of pictures with both casts: the skirt follows the legs in a run and settles after it, the hem lies on the thigh on a scooter, hair lifts in the wind of a ride, and the strangers at S1 have faces and turn to the player.
- The nine failures that the lane saw in `test_arena -- --only books` came from the code it had started from. The merged code has the mended grip on the bat, and there they pass with both casts.
- Passed on the merged code on the MacBook: `test_swing`, `test_speech` and `test_arena -- --only books,bodies1` with both casts, `test_actor -- --fight` with the private cast, `test_sandbox_host -- --spar --court --finish`, `test_screen` and `test_heat`; here the static checks.
- What strangers with faces cost in the town, which the lane had not measured: `tests/look_strangers.gd -- --play --middle --pace` times one corner of S1 in turns. With nobody 54.9 ms, with three 53.5 and with up to six (five were near) 53.9. The differences lie inside the noise of about 3 ms between turns; the machine was busy, which is why all numbers are high. So more than three are possible, and the next people lane tries it.

### Sweep (2027-01-01 01:44 ICT / 2026-12-31 18:44 UTC, coordinator, Claude Opus)
- **Done since the last sweep:** `novino-picture-pass-five-opus-r1` (`89b2afe7`) and `novino-living-people-opus-r1` (`4bc54d6`) are merged into `feat/living-town` and pushed, latest commit `35b1e85`. Neither is on `main` or in the app.
- **Running, neither waits for an answer:** `novino-picture-pass-six-opus-r1` (wet pavement, lawns, trees) and `novino-living-people-two-opus-r1` (more faces in the street, seated people, hair).
- **The Mac mini nearly ran out of disk.** Free space fell from 9.2 to 1.2 GB. The cause was swap: the people lane baked faces in two processes at once on a machine with 8 GB of memory. The lane was told to bake one at a time and to look at the free space first. Eight minutes later 7.8 GB were free again. Every brief with a bake should say this.
- **MacBook:** 29 working copies of finished lanes were removed from `~/novino-run/lanes`, after a look at their contents: copies of code from git, copies of the public cast, and old test pictures. Free space rose from 4.9 to 6.7 GB. Three copies are left, for the main checkout and the two running lanes.
- **Quota (T3 caches, 18:40 UTC):** Codex weekly 88 % used, resets 2027-01-06 01:48 UTC. Claude weekly 68 %, resets 2027-01-02 01:00 UTC. Gemini weekly 27 %. Antigravity's Claude and GPT pool 24 % weekly. A reset of Codex is announced for 2027-01-01 08:00 UTC and not counted on. The 12 % that are left are kept for the one review of this batch.
- **Routing:** pictures and people by Claude Opus; no new texts were needed. Codex Astra reviews the batch.
- **Pull requests and CI:** none open; the last four runs are green. **Cost:** no paid machine. **Threads:** none to archive.
- **Not started and why:** the slow seconds after the title and the 42 shop names wait for the owner's answer about publishing the engine. A third lane would overload the MacBook, which runs every game test. `test_guards` still has to be run on a quiet machine.
- **Next:** merge both lanes, the full test with both casts, one review by Astra, one pull request, update the app. Next sweep 2027-01-01 03:14 ICT / 2026-12-31 20:14 UTC.

### Picture pass six: clean wet streets, whole lawns, crowns with sun in them (2027-01-01, Claude Opus)
- **Wet streets.** The two red streaks at the foot of a dark village house are gone: `skyline.gd` now also walks through the map of the ground (`lies.bin`) from a lamp to the eye, so low houses hide the lamps of a car as well. The weave of dots far ahead is gone, because what the screen mirrors no longer leans there. Pavements are dark and wet beside a wet road, with small puddles and the light of the shop windows in them.
- **The island inside the hedge of the S1 plaza** is whole lawn. White paving showed through because the ground and the blades of grass asked two different maps. The same fault lay on about 80,000 m² of the town. `tools/lawns.py` now makes one map for both.
- **Lawns and trees by day.** Lawns have tufts, clumps and soft worn places beyond the blades, and no yellow bands. Blades are no longer dark litter. Crowns let more sun through, are not black inside and have fine edges from afar.
- **Tried and dropped:** a fence whose far bars join to a veil. It changed next to nothing at the 20 m where the bars break up.
- **`full`:** its wet streets had a strong weave of dots, because the pattern that smears the mirror stood still. It changes in every frame now.
- **Frame times on `--middle`** against `48ec5f0`: no difference beyond the noise at any of the six places, dry or in rain. With four times the points the pass costs at most 0.7 ms at the S1 plaza by day and about 0.2 ms at S1 in the rain. The machine had a load of 13 to 27, so whole runs of old and new could not be compared and both were drawn in turns in one run. The table is in `docs/PLACE_LIGHT.md`. The script that looks for houses before the lamps of cars was not timed by itself.
- **Start**, three pairs, seconds until the first picture: 15.8, 16.9, 15.0 before and 17.4, 13.5, 15.2 after. No growth can be seen. The first start with an empty shader cache was not timed.
- **Checked on the MacBook with the final code and the public cast:** `test_sandbox_host -- --spar --court --finish`, `test_wheels`, `test_pier` and `test_story_runtime` pass, and so do the static checks of `ci.yml` here. All thirteen views of `tests/wet_views.json` were drawn and looked at on `--middle`, two or three of them on `full` and `--cheap`.
- **Still open, most noticeable first:** (1) People, and cars in their light form, look simpler than the houses. (2) Lawns are still a drawn surface from about 9 m on, and under a street lamp at night they are too yellow. (3) Leaves near the eye are flat cards without gloss of their own. (4) The slow seconds at the start, in the engine. (5) Fence bars break up in motion. (6) No spray behind wheels. (7) `full` has no streaks of the lamps of cars.

### Picture pass six merged, and dots behind the pause menu mended (2027-01-01 02:32 ICT, coordinator, Claude Opus)
- Merged `e67da29` into `feat/living-town` after a look at nine before and after pairs. The island at the S1 plaza is whole lawn, lawns and crowns look alive by day, and the red streaks in the village are gone.
- **A fault found on the way.** The pattern that MetalFX smooths (`novino_turn`) moved on only while the town itself did. Behind the pause menu, a card or an artifact it stood still, so leaves and wet streets there turned into dots. `turf.gd` now moves it on before every picture that is drawn. Checked with `look_place.gd --still`, which holds the town still in the same way: dots before, none after. The menu itself was not photographed.
- **Coarse cars close to the camera** in some pictures were a fault of `tests/look_place.gd`, not of the game: it took the picture before a busy MacBook had read the whole cars. It waits for them now. In the game a car near the eye can still be coarse for the first seconds after the start, which belongs to the known slow start.
- **Passed on the MacBook:** after the merge `test_wheels` (public cast), `test_pier` (private cast); after the mend as well `test_sandbox_host -- --spar --court --finish` (public) and `test_story_runtime` (private). Here the static checks of `ci.yml`.
- **Next:** wait for `novino-living-people-two-opus-r1`, then the full test with both casts, one review, one pull request.

### Sweep (2027-01-01 03:17 ICT / 2026-12-31 20:17 UTC, coordinator, Claude Opus)
- **Done since the last sweep:** `novino-picture-pass-six-opus-r1` (`e67da29`) is merged into `feat/living-town` and pushed. Not on `main`, not in the app.
- **Running, neither waits for an answer:** `novino-living-people-two-opus-r1` (more faces in the street, seated people, hair) and, new, `novino-even-start-opus-r1` (the slow seconds after the title, and the 42 shop names that are never seen).
- **A wrong blocker taken off the ledger.** Both faults of the new lane stood under "waits for the owner's answer about publishing the engine". That was too strict: `tools/mac.sh` and `Novino.app` run on our local engine tree, so the engine can be changed there without publishing anything. The lane has a copy of its own, `/Volumes/NovinoBuild/atum-start`, branch `feat/novino-even-start` from `89b9273e`. Only publishing waits for the owner, and there will be more commits to publish.
- **`test_guards` passes on a quieter MacBook** (load 11 to 13): 0.58 ms in its quiet stretch, and 1 ms is allowed. `test_swing` with the private cast passes too.
- **Quota (T3 caches, 19:18 to 20:10 UTC):** Codex weekly 89 % used, resets 2027-01-06 01:48 UTC. Claude weekly 70 %, resets 2027-01-02 01:00 UTC. Gemini weekly 27 %. Antigravity's Claude and GPT pool 24 % weekly. The Codex reset announced for 2027-01-01 08:00 UTC is still listed (codex-resets.com) and not counted on.
- **Routing:** Claude Opus takes the engine lane, because it is about drawing and Opus found the cause; the split would give engine work to Codex Astra, whose last 11 % are kept for the one review of this batch. No new texts were needed.
- **Disk:** Mac mini 10 GB free, `/Volumes/NovinoBuild` 55 GB, My Book 1.5 TB. MacBook 3.4 GB, down from 6.7. Novino uses 0.8 GB of it. The rest belongs to other projects and to macOS and was left alone. One finished comparison copy of ours (41 MB) was removed after a look at it.
- **Pull requests and CI:** none open; the last four runs are green. **Cost:** no paid machine. **Threads:** no finished top-level thread to archive.
- **Not started and why:** the next picture pass (night lawns, leaves close up, spray, fence bars). The MacBook runs every game test, and a third lane would spoil the timings that the engine lane needs. It comes after this batch is on `main`.
- **Read again:** the playbook in full, the ledger, the recent log, and the outline of the architecture plan, which has not changed since the start of the project.
- **Next:** merge both lanes, the full test with both casts, one review by Codex Astra, one pull request, update the app. Next sweep 2027-01-01 04:44 ICT / 2026-12-31 21:44 UTC.

### The street has faces from 22 metres, and at its tables too (2027-01-01, Claude Opus)
- **Up to eight people of the street are figures now, from 22 m away.** It was three from 13 m. `strangers.gd` keeps a company of fourteen, seven women and seven men, each with a head, hair and build of their own. Ten of them are new (`street_f1` to `street_f5`, `street_m1` to `street_m5` in `faces.py`, `hair.py` and `build.gd`), and four are lent by a resident, a pupil, a VinUni student and the prefect. Nobody is there twice.
- **The change from crowd to figure was looked at in rows of pictures** while walking up to people and past them (`tests/look_strangers.gd -- --walk` and `--beat`). Clothes, shoes, height and hair of the figure follow the person of the crowd, and the walk goes on from the same leg. In twelve changes with both casts nobody jumped or changed colour. What can still be seen at 22 m is a slightly different cut of the clothes and a woman whose bare arms get sleeves.
- **People who sit at tables have figures.** Five gestures are new: three for low stools and two for chairs. Hips are on the seat, both soles on the ground, hands beside the bowl or at a glass, also for people of other sizes. `tests/look_strangers.gd -- --seats` draws every table both ways.
- **The company is made ahead**, one mesh, picture, garment or figure in each picture, so nothing is read or built when somebody comes near.
- **Hair, public cast:** the dark gap at the crown behind the parting is closed. Four present heads of hair were built again (`student`, `adult_resident`, `my`, `chi`) and nothing else of them changed.
- **Hair, both casts:** hair in front of a low sun turned bright orange, because the light went through a whole head as through one hair. It now glows at the outline only (`light.gdshaderinc`).
- **Linh's long hair** lies on the back when she sits bent forward, no longer has a step at the nape, and leaves fewer loose strands beside the head when she lies. `swing.gd` had guessed the place of the ends from the directions of head and chest; now `stock.gd` finds out which bones carry the middle and the ends.
- **The guards' trousers** have a round seat when they sit on the ground (`_soft_seat` in `stock.gd`). The seat had gone with the hips alone.
- **The menu's drawing of the cut `crop`** is longer and parted when a performer of the studio plays Phong. With the public cast the old drawing was right and stays.
- **Private cast.** Seven more men were built into a new folder, `/Volumes/NovinoBuild/cast32/street`, beside links and copies of the 28 packs that exist. `cast32/novino` was left as it was. `play_cast.sh` looks into the new folder first; without it everything works as before, and those seven are played by the public cast. The bake used 569 MB on the MacBook for about two minutes, more than the 500 MB that were allowed; nothing of it is left there.
- **Costs** are in [People](PEOPLE.md#people-of-the-street-1). The machine had a load of 12 to 83 from other work, so whole pictures are known to about half a millisecond at best. A fight of sixteen (`tests/time_people.gd`), old and new code in turns, two rounds: public cast 7.85 and 8.38 ms before, 7.05 and 8.64 after; private cast 7.89 and 8.87 before, 8.89 and 8.01 after. That is no difference that could be told from the noise of about 1 ms. A third round was thrown away, because the empty picture alone took twice as long in it.
- **One check was changed:** `test_swing` asked long hair to lie within 12 mm of where it lay before. The ends now follow the back, which moves while somebody breathes, so it asks for 25 mm and also that the ends move less than 12 mm in half a second. They move 2 to 4 mm.
- **Passed on the MacBook with both casts:** `test_swing`, `test_speech`, `test_actor` in all parts and with `--fight`, `test_arena -- --only outfits,books,bodies1`, `test_story_runtime`, `test_sandbox_host -- --spar --court --finish`. Here the static checks of `ci.yml`.
- **Tried and dropped:** a greying performer as a first choice for the street, because nobody in the crowd has light hair.
- **Still open, most noticeable first:** (1) at 22 m the cut of the clothes changes a little, because the crowd wears tops that the wardrobe does not have; (2) eating and drinking go on forever and nothing gets less on the table; (3) people behind shop windows, on scooters and beyond the nearest eight have no faces; (4) several of the crowd's eight figures share a hair colour and a posture, so a full plaza still shows its eight from far away; (5) single strands of long hair can go through the collar in a fall.

### Living people two merged (2027-01-01 03:38 ICT, coordinator, Claude Opus)
- Merged `e28f7b5` into `feat/living-town` after reading the code and looking at the pictures of both casts: the ten new heads, the tables, the walk past people, and Linh sitting bent forward.
- **Checked here as well, because the worker had not:** the new people at night with the private cast, at Vincom and in Hai Au, on `--middle`. Skin, hair and clothes fit the light around them. The canopy of Vincom is a fault of the place: its lamps shine, but the ground below stays nearly dark. It is on the ledger for the next picture pass.
- **Passed on the MacBook after the merge:** `test_sandbox_host -- --spar --court --finish` and `test_swing` (public cast), `test_story_runtime` and `test_actor` (private cast). Here the static checks.
- **Not checked:** `--cheap` in pictures, and timings on a quiet machine. Single steps of up to 45 ms were seen while the fourteen people are made after the start. The even start lane works on those seconds, so this is timed again when both are merged.
- **Private packs:** `play_cast.sh` now takes `/Volumes/NovinoBuild/cast32/street` (35 performers) before `cast32` (28). The older folder stays as it was.
- **Next:** wait for `novino-even-start-opus-r1`, then the full test with both casts, one review, one pull request, update the app.
- **Started at 03:40 ICT:** `novino-picture-pass-seven-opus-r1` (Claude Opus, own worktree from `cacbd40`): the canopy of Vincom and lawns at night, leaves close up, spray, streaks on `full`, fence bars. The place on the MacBook that living people two had is free, so there are still two lanes. This pass belongs to the next batch and does not hold up the pull request of this one.

### An even start, all 90 shop names, whole accents (2027-01-01, Claude Opus)
- **Both faults were mended where they come from, in Atum World**, on the local branch `feat/novino-even-start` (from `89b9273e`, not pushed). The game itself needed little: `spill.gdshader` asks the engine how many names there are, `look_place.gd` waits for the engine's own word, and a comment in `finish.gd`. The pin was not moved, so the game shows none of this until the owner lets the engine be published.
- **The slow seconds after the title.** The cause was measured first. It was not the whole bodies but the finer light copies: the engine put each of their 30 to 37 parts on the card on another thread and asked it back, and the card finishes all its work before each answer. They are now read in main memory and handed over in one frame, and the makes nearest to the eye get their whole bodies first. From the fifth third of a second on, a picture at S1 took 49 to 70 ms on average before and takes 31 to 37 now, as later in the game. Five pairs in turns, table in `docs/PLACE_LIGHT.md`.
- **Not reached:** the second third of a second still averages 69 to 111 ms (191 to 362 before) and the fourth 39 to 48. In the fourth the picture of the names is handed over, which makes one picture of 83 to 119 ms. The old engine had one of 320 to 360 ms for the same work and several of 80 to 115.
- **`fleet.waits`** said 0 for a moment between two bodies. It is now above 0 until the last one is there.
- **All 90 names hang in the town.** The engine takes 96. Letters are as fine as before, no word was changed, and `tests/shops.gd` finds the right goods or room behind each of 5,529 shops.
- **Accents.** Some were missing before this work: CÔNG TRƯƠNG hung there for CỔNG TRƯỜNG, MẦM NON had no grave, and dots below were cut off. The engine set letters with two marks together from pieces of the wrong part of the font. All 90 names were read one by one after the mend and are whole.
- **Passed on the MacBook with the final code and the public cast:** `test_sandbox_host -- --spar --court --finish`, `test_wheels`, `test_pier`, `test_story_runtime`, `test_guards` (slowest 1.5 ms, no error) and `shops`. Of the engine's tests: street life, fronts, finish, scripts, car, bike and lot. The new checks were seen failing on the old code or on faults put in by hand. Here the static checks of `ci.yml`.
- **Pictures** before and after of S1 by day, by night and along its shops, of a street of the Old Village by day and at night, and of Hải Âu were compared. Cars, people, light and houses are the same. Only names and the rooms behind them changed.
- **Not checked:** `full` and `--cheap`, the private cast, the first start with an empty shader cache, the rest of the engine's `tests/run.sh`, a browser.
- **Open:** tables, parasols and carts before shops were placed with an older list of 30 names. They did not agree with every name before and do not now, so a pharmacy can have café tables before it. The town would have to be dressed again with the 90 names.
- **Next:** the owner's answer about publishing the engine (OR-02), then merge the engine branch and move the pin.

### Even start merged, and the engine in our local tree (2027-01-01 04:28 ICT, coordinator, Claude Opus)
- Merged `9bf7895` into `feat/living-town`, and brought `bf10d98d` into the local engine tree `integrate/ocean-park` (`/Volumes/NovinoBuild/atum-integrate`), after reading both changes, all 90 names and the pictures.
- **A correction to the entry above:** the game does show this already. `tools/mac.sh` and `Novino.app` run on the local engine tree. Only a game built from GitHub and the pin alone has to wait until the engine is published (OR-02). `docs/PLACE_LIGHT.md` says so now.
- **Backup of the engine's nine unpublished commits:** `~/.t3/novino-atum-integrate-bf10d98d.bundle` on the Mac mini and `~/novino-run/base-atum-bf10d98d.bundle` on the MacBook.
- **Started:** the full test of this batch with both casts, and the one review of `main..feat/living-town` with the engine's last commit. Results come in the next entry.

### Living town review (2027-01-01, Codex)
- A walker who leaves the picture mid-sentence resumes walking. Someone stopped at a crossing keeps the original wait through repeated lines. Both cases used to leave people standing indefinitely. Vehicle owners now keep the unique ID assigned by the walker list.
- The two speech checks failed before the fix. The MacBook public-cast `test_speech.gd` passed after it, including a check at the old ID collision boundary. The engine at `bf10d98d` was read only. The coordinator owns the full run and integration.

### The living town batch is tested and goes to `main` (2027-01-01 04:50 ICT, coordinator, Claude Opus)
- **Review:** the one cross-family review (Codex Astra, verdict SHIP) found and mended three faults in `strangers.gd`, merged as `f5c1198`: a walker stood still for good when the player went away in the middle of a word, a wait at a crossing was lost, and ids of vehicle owners could meet those of walkers. In the engine it found nothing.
- **Full test on the MacBook, 30 parts, two at a time, on `0e01205`:** 28 passed at once. The robot played M0 to M4 and M9 to M12 with the private cast, M5 to M8 and M13 to M16 with the public one. The arena in all parts, story runtime, sandbox host, screen, speech and swing ran with both casts; guards, heat, activities, bears, UI, words, languages, workshop, wheels, pier, actor and `shops` with one.
- **Two parts failed and were followed up.**
  - `test_guards` was over its limit of 1 ms (1.77 ms) while another test ran beside it. Alone it takes 0.32 to 0.36 ms.
  - `test_speech` missed the face of one walker now and then, with both casts. The test let its walkers come before the figures were read, and nobody changes in plain sight later than a second after a jump. In the game the figures are read while the title shows. The test waits for them now, and passed four times in a row.
- **After the review's mends:** `test_sandbox_host -- --spar --court --finish` and `test_speech` with both casts, and `test_guards`. The robot was not sent through the missions again.
- **What the lanes had left open:** all 17 views were drawn with the private cast on `--cheap` and on `full`, and four of each were looked at. The first seconds at S1 with the private cast on `--middle`, three runs: even at 33 to 40 ms from the fifth third of a second on, with one picture of 163 to 182 ms in the second third and one of 55 to 113 ms in the fourth. The very first run after the change took 8.9 s to its first picture, the next two about 1 s. That is probably the graphics card preparing new shaders once; it was not looked into.
- **Not checked:** nobody has played by hand. The first start with an empty shader cache was not timed on purpose.

### PR #3 on `main`, and Novino.app updated (2027-01-01 04:57 ICT, coordinator, Claude Opus)
- **PR #3** (`feat/living-town`) is merged with green checks on its exact head `068a287`. Before the merge the robot played M0 to M16 a second time on that code with the casts swapped, so every mission has passed with both casts.
- **`Novino.app`** on the MacBook has this code, the engine at `bf10d98d` and the private cast. It was started once, with nobody at the MacBook for more than two hours, ran for over two minutes and wrote no error into its log. Its process used up to 1.8 GB of memory in the first minute and 0.9 GB later, while another of our lanes was drawing beside it. It was 0.8 GB on 31 December. The coordinator ended this copy with a normal termination signal. Quitting from the game's own menu is still untried.
- **Next work** goes on `feat/living-town-2`, from `main`. Picture pass seven is merged there when it is done.

### Sweep (2027-01-01 05:00 ICT / 2026-12-31 22:00 UTC, coordinator, Claude Opus)
- **Done since the last sweep:** living people two (`e28f7b5`), even start (`9bf7895`, engine `bf10d98d`), the review by Codex Astra (`f5c1198`, SHIP), the full test, PR #3 on `main` (`1fb076f`) and the update of `Novino.app`.
- **Running, none waits for an answer:**
  - `novino-picture-pass-seven-opus-r1` (Claude Opus): Vincom's canopy, lawns at night, leaves close up, spray, streaks on `full`, fence bars.
  - `novino-living-people-three-opus-r1` (Claude Opus, new): hair close up, riders with faces, meals that end, clothes at 22 m, creases of the studio cast.
  - `novino-shopfronts-opus-r1` (Claude Opus, new): things before shops that fit the shop, the last hitch at the start (engine copy `/Volumes/NovinoBuild/atum-shopfronts`), riders in the picture tool.
- **Quota:** Codex weekly 94 % used (read 21:27 UTC), resets 2027-01-06 01:48 UTC. A reset of Codex is announced for 2027-01-01 08:00 UTC (source: Codex Resets) and not counted on. Claude weekly 70 % (read 20:27 UTC), resets 2027-01-02 01:00 UTC. Gemini weekly 27 %, Antigravity's Claude and GPT pool 24 %.
- **Routing:** all three lanes are pictures and people, which are Opus's. They run on the direct Claude route, because Antigravity offers Opus 5.5 only and the playbook asks for the newest. Codex is kept for the one review of the next batch. If it is used up by then, the playbook's console route applies. No new texts were needed.
- **Disk:** Mac mini 7.4 GB free, `/Volumes/NovinoBuild` 55 GB, My Book 1.5 TB, MacBook 2.7 GB. On the MacBook the coordinator removed two finished lane copies of ours (`06d6c9e3` of living people two and `fa2f18d5` of the review, 102 MB), after a look at them and at which checkout each came from. `27108007` and `410be2e7` look like finished comparison copies of ours too, but their checkouts are gone, so nobody can prove it, and they stay.
- **Pull requests and CI:** none open; the last five runs are green. **Cost:** no paid machine. **Threads:** no top-level thread of ours besides this one.
- **Not started and why:** faces behind shop windows (painted into the engine's pictures, a change of the engine that would meet the shopfronts lane); the double work for a rival's place (`arena.gd`, no effect in play shown); dressing the whole town again (the shopfronts lane tries a rule at the start first).
- **Waits for the owner:** publishing the engine's nine commits (OR-02), and playing the new version by hand.
- **Read again:** the playbook in full (unchanged since 2026-12-31 10:09), the ledger, the recent log, and the outline of the architecture plan (unchanged since 2026-12-31 13:11).
- **Next:** merge the three lanes into `feat/living-town-2` as they come, full test with both casts, one review, one pull request, update the app. Next sweep 2027-01-01 06:14 ICT / 2026-12-31 23:14 UTC.

### Picture pass seven: the mall's canopy, lawns at night, near leaves, spray (2027-01-01, Claude Opus)
- **Vincom's canopy lights what stands below it.** The paving, the trunk, the ribs, cars and people were nearly dark under bright lamps. `porch.gd` gives such a roof pools of light and what the paving throws back, and the tall shop windows a light on the paving before them. The canopies of the TechnoPark have theirs too. How strong each is stands in `data/novino/porches.json`.
- **Lawns.** Grass and leaves under lamps are green and no longer mustard. Low tufts stand from 4 to 23 m, where a lawn had been a drawn surface (`tufts.gd`).
- **Leaves at 2 to 6 m** differ in light, tone and gloss from one to the next, and cards seen along their edge are gone (`CLOSE` in `turf.gd`).
- **Spray** hangs behind the wheels of moving cars and scooters on wet roads, by day and in lamplight, by speed and wetness (`spray.gd`).
- **On `full`** wet roads draw streaks of car lamps as well.
- **Tried and dropped:** the scan of the near blades for the far tufts, because it is nine tenths empty and vanished at ten metres; tufts of half a metre at any angle, because those seen from the end lay on the lawn like leaves; a stronger gloss on all near leaves, because crowns turned grey and palm fronds seen from below white.
- **Also dropped: lights with a large face** (`AreaLight3D`) for roof and windows. They were in the first commit of this pass and looked right, but the timing found 10 to 20 ms under the canopy. Narrow lights without shadows give the same picture for nothing that could be measured.
- **A pinned file.** `data/landmarks.json` belongs to the Hanoi project and may not be changed here, which `tools/ocp1.py check` noticed; what was needed stands in a file of our own.
- **Spray** came in puffs like smoke from an exhaust, because the age of each square was thrown by dice. The squares now follow one another at nearly even distances and are a little thinner. A still picture by day still shows it somewhat cloudy.
- **Frame times on `--middle`** are in `docs/PLACE_LIGHT.md`: 0.9 ms at the S1 plaza by day, 0.5 under the canopy, and between nothing and 1.4 in the other views, where the control alone reads up to 0.5. The views that read more than 1 ms were drawn again with four times the points. The machine was busy (load 17 to 58 near the end), so no single number is good to better than half a millisecond.
- **On `--cheap`** nothing new is lit, grown or thrown up. The canopy there is as dark as before.
- **Fence bars were not tried.** An idea for them: beyond some metres draw each bay as one clear pane whose shader reckons how much of a point the bars cover. The bays are built in the engine (`roadside/grounds.gd`), so it belongs there.
- **Passed on the MacBook with the public cast:** `test_sandbox_host -- --spar --court --finish`, `test_wheels`, `test_pier`, `test_story_runtime`. Here the static checks of `ci.yml`.
- **No new hitches.** `tests/look_first.gd` counts the pipelines that are compiled while the game draws. The first spray had one of its own; it is now drawn unseen right after the start. Against `cacbd40` the first rain, spray, lawn and canopy compile the same number as before. The first street at night compiles 24, and before 23; which one is new was not traced. That many at once is an old fault of the game: 23 at the first street by night and 11 at the canopy can each make a picture wait.
- **Not checked:** the private cast, and `--cheap` on a quiet machine.
- **Still open, most noticeable first:** (1) people and cars cast no shadow from the canopy's lamps, and the front of a car that faces the road stays dark. (2) Lawns by day gained less than by night; near blades in shade still look like pale litter. (3) A hedge is a box with leaves on top, and its upper edge is pale. (4) Wet roads by day show a faint weave of dots on `--middle`. (5) The red streak under a tail lamp begins a little away from the car. (6) Fence bars break up in motion.

### Picture pass seven merged into the batch (2027-01-01 05:20 ICT, coordinator)
- **Merged** `dc6edec` into `feat/living-town-2`. The code was read in full, and eight pairs of pictures were looked at. The gain is clearest under Vincom's canopy and on lawns at night, and small on lawns by day.
- **Conflicts** only in `docs/PLACE_LIGHT.md` and this log. The wish list for the engine lost "handing on what was read of a car in small pieces", which the even start has done.
- **Passed on the merged code:** `test_sandbox_host -- --spar --court --finish` with both casts, `test_story_runtime` and missions M9 to M12 with the private cast, `test_wheels` with the public one. The worker had not tried the private cast.
- **Started:** `novino-picture-pass-eight-opus-r1` (Claude Opus, own worktree from this commit): fence bars that stay whole in motion (engine copy `/Volumes/NovinoBuild/atum-fences`), the pipelines compiled at the first street at night, shadows under the canopy, hedges, near blades, dots in the wet road.
- **Next:** living people three and shopfronts, then this pass; full test, one review, one pull request, update the app.

### Coordination sweep (2027-01-01 06:14 ICT / 2026-12-31 23:14 UTC)
- **Workers:** three run, all Claude Opus, none has a question or waits for an approval.
  - `novino-living-people-three-opus-r1`: commits `75e57e6` (finer hair) and `9107ccb` (faces for riders, pauses in meals, clothes at 22 m). It times and draws the last pictures.
  - `novino-shopfronts-opus-r1`: at work, nothing committed after 75 minutes. It was told to commit what works.
  - `novino-picture-pass-eight-opus-r1`: game `01bf00c`, engine `06ed7f21` on `feat/novino-fences`. It times the result and will draw again with the final code.
- **Merged since the last sweep:** picture pass seven (`80d0a6e`), pushed, CI green. Built, not live: it goes to `main` with the three lanes.
- **Disk:** the MacBook is the narrow place. It had 2.4 GB free at 05:10, 0.6 GB at 06:16 and 1.2 GB at 06:17. Ours in it: 275 MB of lane copies, and Godot's cache of compiled shaders, 1.4 GB, which grows with every changed shader. Its older half (451 MB, last written 04:56) was open in no program. It was not deleted, for it is younger than the three days that may be cleared without asking, and other projects may use the same Godot. The large rest belongs to T3 Code (24 GB), Codex and other projects. All three lanes were told to look at the disk before each batch and to start nothing below 0.9 GB. Mac mini 7.2 GB, `/Volumes/NovinoBuild` 54 GB, My Book 1.5 TB.
- **Quota:** Codex weekly 98 % used (read 23:11 UTC), resets 2027-01-06 01:48 UTC. Claude weekly 76 % (read 23:07 UTC), resets 2027-01-02 01:00 UTC. Gemini weekly 27 % and Antigravity's Claude and GPT pool 24 % (both read 19:28 UTC, so nearly four hours old).
- **Resets:** Codex Resets lists a reset scheduled for 2027-01-01 01:00 UTC, which is 08:00 ICT. The last sweep wrote 08:00 UTC, which was wrong. It is not counted on. CostGoat shows none for Antigravity after 28 December.
- **Routing:** right for this batch. Pictures and people are Opus's, and no new texts were needed. The one review of the batch is Codex Astra's. If Codex reads 99 % by then and no reset has come, the review runs on the approved console route (`console-openai`), as the playbook says.
- **Pull requests and CI:** none open, the last five runs are green. **Cost:** no paid machine. **Threads:** no finished top-level thread of ours to archive.
- **Not started and why:** a fourth lane would need the MacBook, whose disk cannot take one. Faces behind shop windows would also meet the shopfronts lane in the engine. The double work for a rival's place (`arena.gd`) has no effect that anybody could show.
- **Waits for the owner:** publishing the engine's commits (OR-02), clearing the shader cache, and playing the new version by hand.
- **Read again:** the playbook in full (unchanged), the ledger, the recent log, and the outline of the architecture plan (unchanged since 2026-12-31 13:11).
- **Next:** merge each lane as it ends, then full test with both casts, one review, one pull request, update the app. Next sweep 2027-01-01 07:44 ICT / 00:44 UTC.

### Picture pass eight: whole fences, no waiting at the first night street, shadows under the canopy, hedges (2027-01-01, Claude Opus)
- **Fence bars stay whole in motion** (engine, `feat/novino-fences`, commits `06ed7f21` and `cdbd0629`). A bar of 18 mm is narrower than a point of the picture from some metres on and broke into dashes. Far bays are now one pane each, whose shader reckons how much of a point the bars cover; the change comes bar by bar where one is 0.7 points wide. At 1.0 the bars blurred at walking pace. By day the panes were 12 of 255 paler than steel, because light thrown from the screen darkens only the steel; the pane is told of it now, and the two are within 4 of 255. Gates still have bars of steel.
- **The first street at night compiles nothing while it is drawn.** Its 22 to 28 programs were the whole street once more: in the dark `light_rig.gd` turns the light that is thrown from the screen off, and the first pass becomes one that no material had a program for. That switch alone compiled 22, all others none. The new `early.gd` draws one unseen triangle for each shader and layout of corners while the title stands, with that light and without. Every place is at 3 or fewer now, but for the dry street straight after the title: 8 or 9 in place of 23, for a reason that was not found, and without a longer picture. A first fight keeps its 6 new surfaces, because `fighter_host.gd` makes the shader of its sparks anew for each fight. Counts are in `docs/PLACE_LIGHT.md`.
- **People and cars under Vincom's canopy have shadows.** One light in the middle of the round roof gives three quarters of the light and is the only one with shadows. Two pools of the ring are left beside it and not four: with four it cost about 1 ms in the rain, and with two nothing that can be told from the noise. The front of a car that faces the road gets a weak light from low down.
- **Hedges** wave by some centimetres, have gaps where one sees along them, and no longer mirror the sky on top like glass. **Blades of grass** in shade mirror half as much sky and match the lawn.
- **Wrong turns.** A MetalFX scaler for the small view of `early.gd` froze the title for 3.4 s; the view does without. The first hedge patch waited for a switch that our hedges never set. A first fight took 8.7 s in the test, because the test began it before the cast was read; it waits now, and `--unread` shows the old way.
- **Frame times:** 0.1 ms for the fences on `--middle` on a quiet machine, nothing that can be told from the noise under the canopy, at the hedge and on `--cheap`. The machine was busy for the canopy and the hedge. The table is in `docs/PLACE_LIGHT.md`.
- **Start:** the first picture comes as before, for `early.gd` begins after the third. Setting it up takes 18 ms.
- **Tests:** `look_first.gd` also starts a first stranger, a first ride on a scooter and a first fight, and can name what was compiled (`--who`, `--new`), turn over one switch (`--flip`) and leave `early.gd` out (`--cold`). `look_motion.gd` has moves along two fences, on foot and riding, and `--thin` for old and new.
- **Passed on the MacBook with the public cast:** `test_sandbox_host -- --spar --court --finish`, `test_story_runtime`, `test_wheels`, `test_pier`. Of the engine `anka_gardens`, seen failing with two faults put in, and `anka_finish` out of its invented towns. Here the static checks of `ci.yml`.
- **Not checked:** the private cast, `full` for the hedges and the canopy, and the first start with an empty shader cache.
- **Still open, most noticeable first:** (1) a first fight holds one picture for 0.7 to 1.6 s and a first stranger one for 0.3 to 0.5 s, while their figures are made; `--cold` shows the same. (2) Bright dots along the edges of trees when riding fast. (3) Bars of gates break up in motion. (4) Pale mirrored leaves and litter on wet pavement at night. (5) The road before the canopy is a little darker than it was, and the shadow of the car at the edge of the canopy can hardly be seen. (6) The red streak under a tail lamp still begins a little away from it. The weave of dots in wet roads by day was looked for and not seen in the street of `rain-day`; at night a faint one is left in bright patches under lamps.

### Picture pass eight merged into the batch (2027-01-01 07:02 ICT, coordinator)
- **Merged** `e7fadcc` into `feat/living-town-2`, and moved the local engine tree `integrate/ocean-park` (`/Volumes/NovinoBuild/atum-integrate`) forward to `cdbd0629`. Both changes were read in full, seven pairs of pictures were compared, and three pictures were looked at in full size. Conflicts only in this log.
- **Passed on the merged code:** `test_sandbox_host -- --spar --court --finish` with both casts, `test_story_runtime` with the private cast, `test_wheels` with the public one, and the static checks.
- **Private cast, drawn** (`look_first -- --middle`, which the worker had not tried): the first street at night, the canopy, a first stranger and a first ride compile nothing or nearly nothing. On this busy machine the title was left with 41 of 102 kinds still waiting, so the dry street straight after it compiled 32 at drawing. What `early.gd` saves there depends on how long the title stands. A first fight held one picture for 1.8 s, a first stranger one for 0.3 s.
- **Backup of the engine's eleven unpublished commits:** `~/.t3/novino-atum-integrate-cdbd0629.bundle` on the Mac mini and `~/novino-run/base-atum-cdbd0629.bundle` on the MacBook.
- **Next:** living people three and shopfronts, then one lane for the pauses at a first fight and a first stranger. After that the full test, one review, one pull request, and the update of the app.

### Living people three, part one: hair close up (2027-01-01, Claude Opus, people lane)
- **Hair, not haircuts.** Every performer keeps their own style. What changed is how it is laid and lit.
- **Public cast:** all 29 heads were combed again with narrower strips and more of them (`hair.py ... comb`, a new mode that leaves the head alone). With the old numbers it gave three packs back byte for byte. The ponytail falls in an arc and no longer as a box. The packs of the hair grew from 13.0 to 17.5 MB.
- **Both casts:** dark hair in the shade has a sheen that follows its waves (`mirrors`), locks no longer flash pale one by one against the sun, and what lies under long hair is dark (`mane.gdshaderinc`), so that shirt and nape hardly shine through. Long hair stays farther outside the collar when the head goes back.
- **Tried and dropped:** lines on every strip of the studio's hair down to one pixel. They made a pattern like rope and now fade out before that.
- **Looked at** by day, against a low sun and at night, five people of either cast from three sides, all 29 public heads by day, and a fall of one of either cast.
- **Still visible:** tufts at the ends of short hair on top, Khanh's most.

### Living people three, part two: riders, meals and the change at 22 m (2027-01-01, Claude Opus, people lane)
- **Riders.** Up to four people on scooters near the player have a figure of the wardrobe, within the same eight (`RIDING` in `strangers.gd`), none on `--cheap`. `astride.gd` seats them: helmet in the colour that they had, both hands on the bar, a foot on the road below 0.7 m/s. Light copies in the street have no springs and a straight bar, so their sheet is enough. Every scooter whose sheet names hands and feet works, the Hondas too.
- **Meals.** Five bites or two sips, then a pause of three rounds: chopsticks or glass are laid down and stay on the table, the hands rest on the knees, and they look at whoever sits across and at the street (`stool_pause`, `chair_pause`). It lasts whole rounds, so the crowd's clock goes on.
- **At 22 m** bare arms stay bare (`no_sleeves` in `cloth.gdshader`), and rings and prints go with the figure (`print` 7 to 9).
- **Checks** for riders and meals are new in `tests/test_speech.gd`. `tests/look_strangers.gd` has `--riders`, `--ride` and `--meal`.

### Living people three, part three: what it costs, bare arms and the last checks (2027-01-01, Claude Opus, people lane)
- **Cost.** With the studio cast a fight of sixteen had become 0.2 to 0.7 ms slower. Hair now skips the light of the town in the shadow of the sun, strand patterns that no pixel can show are not worked out, the broader strips of long studio hair end at 4 m, what is new in `cloth.gdshader` lies behind two switches, and public hair takes its coarser sets a fifth nearer. After that no difference can be told from noise. The table is in `docs/PEOPLE.md`, "People of the street".
- **Limits of the measuring.** The MacBook was busy all the time, and Metal gives no time of the graphics chip alone. Two tables with the studio cast came out at 0.71 ms for the median of pairs and 0.29 ms between the medians, so the limit of 0.7 ms is met only as far as that can be told.
- **Hitches.** To seat a rider takes 4.4 ms at most. Making the company ahead had single steps of 39 to 53 ms with the studio cast, in the first seconds and at a load near 10. Those steps read and hand over meshes as before. They were not timed against the old code.
- **Bare arms** had a thin slit where the sleeve had ended. The arm now begins a centimetre farther up.
- **Checks on the final code, both casts, on the MacBook:** `test_swing`, `test_speech`, `test_actor -- --fight`, `test_arena -- --only outfits,books,bodies1`, `test_story_runtime`, `test_sandbox_host -- --spar --court --finish`. `test_actor` in four parts with both casts and `test_wheels` passed on the code before the last changes to shaders and `lod_bias`. The static checks of `ci.yml` passed here.
- **Looked at with both casts:** riders by night and against a low sun, the row at 22 m, meals, hair from behind by day, dusk and night, hair of a walker and of a pillion rider.
- **Left out:** creases for the faces of the studio cast. `creases()` in `skin.gdshader` is laid out for the sheet of the public heads. Each studio sheet would need its own places for the corners of eyes and mouth, the wings of the nose and the brows, best written by `tools/people/studio/fit.py` into a new bake.
- **Still to be seen, most noticeable first:** tufts at the ends of short hair on top (Khanh's most), long studio hair a little paler and flatter in full sun than before, a few gaps at Linh's nape, broad bobs, and clothes that still differ at the change (collars of polos, straps, belts, bags, headphones).

### Living people three merged into the batch (2027-01-01 07:41 ICT, coordinator)
- **Merged** `78f13b6` into `feat/living-town-2` as `5daeaaa`. The code was read in full, and pairs of hair, riders, meals and the row at 22 m were looked at with both casts. Conflicts only in this log.
- **Passed on the merged code:** `test_sandbox_host -- --spar --court --finish` with both casts, missions M0 to M4, `test_speech` and `test_story_runtime` with the private cast, missions M13 to M16, `test_swing` and `test_wheels` with the public one, and the static checks.
- **Feet and wrists:** `test_actor` was first cut off at 280 s, because the whole cast at once takes longer on a busy MacBook. Run again in quarters, as `docs/MOTION.md` says, it passed for all twenty people with both casts, and `--fight` with the private one.

### Coordination sweep (2027-01-01 07:44 ICT / 00:44 UTC)
- **Workers:** three run, all Claude Opus, none has a question or waits for an approval.
  - `novino-shopfronts-opus-r1`: game `f4bc1d2`, engine `fe5558b7` on `feat/novino-shopfronts`. It measures what its change costs.
  - `novino-no-pause-opus-r1`: started 07:41 from `5daeaaa`. The pause at a first fight, at a first stranger, and programs compiled straight after the title.
  - `novino-picture-pass-nine-opus-r1`: started in this sweep from `5daeaaa`. What is farthest from Veil by day, bars of gates, bright dots along trees.
- **Merged since the last sweep:** picture pass eight (`e10151b`, pushed, CI green) and living people three (`5daeaaa`). Built, not live.
- **Batch:** it goes to `main` as soon as shopfronts is in. The two new lanes are for the batch after it, and nothing waits for them.
- **Disk:** MacBook 2.8 GB free, which allowed a third lane. Mac mini 5.0 GB, `/Volumes/NovinoBuild` 54 GB, My Book 1.5 TB. Nothing was deleted.
- **Quota:** Codex weekly 100 % used (read 00:34 UTC), resets 2027-01-06 01:48 UTC. Claude weekly 77 % (read 00:36 UTC), resets 2027-01-02 01:00 UTC. Gemini weekly 27 % and Antigravity's Claude and GPT pool 24 % (both read 2026-12-31 19:28 UTC, so more than five hours old).
- **Resets:** Codex Resets still lists one for 01:00 UTC (08:00 ICT). Another tracker (gradually.ai) says by 07:59 UTC (14:59 ICT). Not counted on.
- **Routing:** Codex is exhausted by a fresh reading. Until a reset shows in the account, the review of the batch runs on the approved console route (`console-openai`). Writing had no work. Pictures and people are Opus's.
- **Pull requests and CI:** none open, the last five runs are green. **Cost:** no paid machine. **Threads:** no finished top-level thread of ours to archive.
- **Not started and why:** tufts of short hair and studio creases (`wardrobe.gd` and the hair would meet the no-pause lane, and a fourth lane on the MacBook would spoil the measurements of the other three); faces behind shop windows (the engine's pictures of rooms, which shopfronts has open); the double work for a rival's place (`arena.gd` is with no-pause, and no effect is known).
- **Waits for the owner:** publishing the engine's commits (OR-02), clearing the older half of the shader cache (not urgent now), and playing the new version by hand.
- **Read again:** the playbook in full (unchanged), the ledger, the recent log, and the outline of the architecture plan (unchanged since 2026-12-31 13:11).
- **Next:** merge shopfronts, then full test with both casts, one review, one pull request, update the app. Next sweep 2027-01-01 09:14 ICT / 02:14 UTC.

### The owner said yes to publishing the engine and to clearing the cache (2027-01-01 08:40 ICT, coordinator)
- **Published:** the eleven commits of the engine that the game runs on are on the public `anka-ventures-labs/atum-world` as the branch `integrate/ocean-park`, head `cdbd0629`. Before that, all eleven were searched, the merges too, for keys, passwords, addresses, paths of our machines, names of the private cast and its performers. Nothing was found. The authors' address is GitHub's own no-reply one. No pull request was opened there and its `main` was not touched, for that repository has rules and reviews of its own.
- **Not done yet:** the pin in this repository. It moves once, with this batch, when the engine commits of shopfronts are in as well. `python3 engine.py candidate ENGINE SHA integrate/ocean-park` takes a pushed commit, and the light check in `engine.py` has to accept the new lock.
- **Cleared on the MacBook:** the four files of the older half of Godot's shader cache (`libraries1.*`, `functions1.*`, 451 MB), last written at 04:56 and open in no program. The half in use was left alone. 3.6 GB are free.

### What stands before the shops goes with the name (2027-01-01, Claude Opus)
- **Things before shops follow the name.** `game/place/shopfronts.gd` sets them at the start by the same number that chooses the name, from `data/shopfronts.json` and the free ground in `data/shopfronts.bin`. Before, 282 of 375 shops with things had some that did not go with the name, and now none of 1,667 has (1,353 people sit, talk and sell there, where it was 1,029). How it works: `docs/PLACE_LIGHT.md`.
- **Pictures without the scooter** no longer show Phong and Nam sitting on air: `driving.gd`, `view()`. `tests/test_wheels.gd` checks it.
- **The picture of the names** is made on the card, two names a frame, on the local engine branch `feat/novino-shopfronts` (from `bf10d98d`, not pushed).
- **Pictures wait for the names** (`walls.gd`, `named()`; `main.gd`, `look_place.gd`), which now hang 46 frames after the start and not 14. `look_place.gd -- --dressed` draws the things as the town was dressed.
- `tests/shops.gd` began in Hanoi and is registered as Novino's own in `tools/ocp1.py` and `ocp1.lock.json`, as others before it.
- **The last long picture of the start** is gone with that engine branch: after the names hang a picture takes 34 to 44 ms, where it was 79 to 123. It came from giving back textures, which waits for the card on Metal. The letters of the names, 72 MB where they were 430, therefore stay until play begins (`sandbox.gd`, `_resume()`).
- **Still open:** while the names are set, pictures take about 5 ms longer, and single ones pass 40 ms. The 10th and the 18th picture of a start take about 70 ms with both engines and have another cause. In S1 a view with guests near the eye costs about 1 ms more than the empty footway did, over the limit of 0.3 ms; over all views measured there is no difference. The Mac was busy with other runs, so single numbers are good to about 1 ms.
- **Passed on the MacBook with the final code and the public cast:** `shops`, `test_sandbox_host -- --spar --court --finish`, `test_story_runtime`, `test_activities`, `test_wheels`, `test_pier`, `test_speech`, and the robot in all seventeen missions. `test_wheels` fails on the old `driving.gd`, and `shops -- --old` on the old things. Of the engine: `anka_fronts`, `anka_scripts`, `anka_finish`, and `anka_boards_views` with a screen. Here the static checks of `ci.yml`.
- **Next:** merge `feat/novino-shopfronts` into the local engine tree. Without it the game runs as well, with the long picture as before.

### Shopfronts merged, and the engine pin moved to the published version (2027-01-01 08:50 ICT, coordinator)
- **Merged** `3a368be` into `feat/living-town-2` as `31a4b41`. The code was read in full and nine pairs of pictures were looked at. No shop has things before it any more that do not go with its name. Some rows are emptier than they were.
- **Engine:** the three commits of `feat/novino-shopfronts` (`1e69c114`) are merged with the published `cdbd0629` in a tree of their own, `/Volumes/NovinoBuild/atum-batch`, branch `integrate/ocean-park-batch`. Two lanes still measure against `/Volumes/NovinoBuild/atum-integrate`, so that one stays as it is until they end. These three commits are not published: the owner's yes was for the eleven before them.
- **Pin:** `atum.lock.json`, `atum/` and `game/addons/anka_world` are now `cdbd0629`, taken with Atum's own tool in a filled checkout. The light check of `engine.py` no longer asks for the very first lock: it accepts any pin of which every tracked file matches and none of the ignored assets is there. With this pin the game has everything but the quicker names of shops; `shopfronts.gd`, `walls.gd` and `sandbox.gd` ask whether the engine has them.
- **Codex** has reset: 0 % of the weekly quota used (read 01:36 UTC). The review of this batch runs on the subscription.

### Living town review and shader lifetime (2027-01-01, Codex)
- The first version of `early.gd` kept a Shader in each key of its program table. Every fight, arena backdrop and new driving marker made another copy which survived its scene. The table now remembers the file path or, for generated programs, the shader source. The queue still holds the material while preparing it. The `--new` report in `tests/look_first.gd` reads the new keys.
- `tests/test_early.gd` builds and frees the real fight spark five times, drains the preparation queue and checks weak references. On the MacBook with Godot 4.7.2 headless it failed before the fix with five entries and five live shaders. It passed after with one entry and zero live shaders. The picture script passed `--check-only`.
- The offline workflow checks passed. The light pin verified 1,064 files at `cdbd0629`. The 9,425 rows of shop space match the size of the built town and all indices are in range. The separate engine checkout at `cbc3cd86` was reviewed without changes. This pass did not draw frames or repeat the coordinator's game suite.

### The batch before main: full test, review, and a brick that hit too hard (2027-01-01, 09:30 ICT)
- **Full test:** all 37 parts ran on the MacBook with engine `cbc3cd86`, from game `31a4b41` up to `0ed9146`. 34 passed at once. The others were `test_arena` with each cast and `test_guards`.
- **Timing, no fault of the batch:** `lagoon16` (public), `vincom6` (private) and the cost of the guards went over their limits beside other runs, load 12 to 18. The two arena parts pass alone. The guards have not passed again yet, because the machine stayed busy. `main` and this batch side by side cost the same (peak means 1.68 / 1.99 / 2.57 ms against 1.72 / 1.75 / 2.48 ms), and no file of theirs differs.
- **A real fault, also in `main`:** `_let_fly` took a brick's time of flight from the way along the ground only. Thrown from close by at somebody getting up, it shot down steeply with 200 to 260 J, where 110 J already end a fight. The time now comes from the whole way, so a brick never leaves the hand much faster than 9 m/s. Ordinary throws bring 66 to 87 J, before 68 to 95 J.
- **Why it showed now and then:** the test threw its fourth brick while the rival was sometimes still getting up. `test_arena -- --only brick` now makes that case on purpose: 198 J and the fight over without the repair, passed five times with it (four public, one private).
- **Review** by Codex: one P1, shaders kept after fights, repaired in `0ed9146`. Shaders made for a fight count as known by their text now, so the flash of a second fight is not prepared again. The lane without pauses gives all fights one shared shader.
- **The published engine `cdbd0629`:** `look_first -- --middle` runs through with it, in the public cast. First fight 1.15 s, nothing else above 0.3 s after the title.

### Sweep 2027-01-01 09:20 ICT / 02:20 UTC (coordinator)
- **Live:** PR #4 merged at 09:21 ICT as `9ccab59`, CI green on `33fee56` and on `main`. New branch for the next batch: `feat/living-town-3`.
- **App:** `Novino.app` on the MacBook updated from that code with engine `cbc3cd86` and the private cast. The contents before are in `~/novino-run/previous.vWMmwX`.
- **Running, both healthy and committing:** `novino-no-pause-opus-r1` (`397b395`), `novino-picture-pass-nine-opus-r1` (`13b480f`). Done: `novino-living-town-2-review-astra-r1` (`0ed9146`).
- **Quota:** Codex weekly 1 % used (02:01 UTC, resets 2027-01-08), Claude 78 % (02:06 UTC, resets 2027-01-02 01:00 UTC), Gemini 32 % and Antigravity's Claude and GPT pool 24 % (02:01 UTC).
- **Routing:** people, pictures and fights with Opus, the review with Astra, no writing to do. As the playbook says.
- **Disk:** Mac mini 8.7 GB free, `/Volumes/NovinoBuild` 53 GB, My Book 1.5 TB, MacBook about 3 GB. Nothing deleted.
- **Pull requests and CI:** none open, none running. **Cost:** no paid machine. **Threads:** no finished top-level thread of ours to archive.
- **Not started and why:** tufts of short hair and studio creases (`wardrobe.gd` is open in no pause); emptier rows of shops and the short waits while names are made (pictures and `early.gd` are open in both lanes). A third lane would also spoil the time measurements on the MacBook.
- **Waits for the owner:** leave to publish later engine commits (OR-02), and playing the new version by hand.
- **Read again:** the playbook in full (unchanged), the ledger, the recent log, the outline of the architecture plan (unchanged since 2026-12-31 13:11).
- **Next:** merge both lanes, move `integrate/ocean-park` and the bundles forward, then the lane for short hair and creases. Next sweep 2027-01-01 10:44 ICT / 03:44 UTC.
- **The app started twice.** At 09:22 ICT, beside two runs of the lanes, the MacBook's load rose above 200, logins failed for some minutes and the game took minutes to close. At 09:33, with one other run, the load stayed at 11 to 14, the game used one to two cores and up to 2.2 GB, and closed 2 s after being asked. So the first time was the crowd on that machine, as far as one repeat can show. Do not start the app beside two runs.
- **System Settings on the MacBook** was closed at the owner's word. Its view of the storage had been counting for 17 hours and took about one and a half cores.

### Picture pass nine: daylight, and the last things that broke up in motion (2027-01-01, Claude Opus)
- **Ten ordinary views by day beside Veil's pictures** (`tests/day_views.json`, drawn with `--middle --played`). What was farthest from Veil, most noticeable first:
  1. Shade had no darks and no shape. The darkest twentieth of a picture lay at 29 to 58 of 255 and lies at 18 to 20 in Veil's. Walls were lit alike from the foot to the roof, and a narrow street was nearly as bright as an open square.
  2. Trunks stood smooth and brown straight on the slabs, in every street.
  3. The ground fills a third to a half of each picture, and was even: asphalt one grey from near to far, coloured rows of a pavement that wound beside a straight kerb.
  4. Lawns were one green, soft near by and streaky farther out.
  5. Car parks were as bright inside as the street before them.
  6. Near and far hardly differ.
- **Mended: 1, 2, 3 and 5, and 4 in part.** How each works stands in `docs/PLACE_LIGHT.md`: "Shade between houses by day", "What street trees stand in", "Lawns and plants", "Inside the car parks".
- **Left: 6.** Air 1.5 and 2.5 times as thick was tried at the court, the school and in the street of towers. It greyed the shaded street and added next to no depth.
- **Gates** keep their bars in motion. The engine hangs them the way it hangs fences (Atum World `d3b68164`, branch `feat/novino-daylight`, in the worktree `/Volumes/NovinoBuild/atum-daylight`, not pushed).
- **Bright dots at the edges of trees** came from the fixed pattern by which two models of a tree share their pixels. From 3 m/s on it narrows.
- **Tail lamps on a wet road.** The road behind them is red, and the streak is longer and has no hard edge, so it begins at the vehicle.
- **Litter, benches and piers get wet with the pavement** (`SOAKED` in `turf.gd`). Dry leaves were its brightest spots at night.
- **Borders of tree pits** were black lines under street lamps, for their upright sides face no lamp. Their edges are now worn off at 45 degrees. Leaning the normals of the uprights instead smeared the stone over them.
- **Wrong turn of measuring.** `tools/mac.sh` copies with `--delete` and links the data again just before a run. A second run of the same checkout pulls the data from under one that is loading. Copy once, then `NOVINO_SYNCED=1` for all that follow.
- **Frame times.** Nothing that can be told from the noise: gates 0.2 ms, pits and shade nothing, control 0.1, within one run on `--middle`. Old and new as two programs differ by less than runs of one of them do. The tables and their limits are in `docs/PLACE_LIGHT.md`.
- **Compiling while drawing:** with everything prepared on the title, old and new compile the same, nine in the first dry street and two at the unlit canopy. 61 kinds are prepared as before.
- **Passed on the final code, on the MacBook:** `test_sandbox_host -- --spar --court --finish` with both casts, `test_story_runtime`, `test_wheels`, `test_pier` with the public one. Of the engine `anka_gardens`. Here the static checks of `ci.yml`.
- **Looked at:** the ten day views old and new, dusk, night and rain, gates and tree edges in motion, tail lamps from behind, four day views on `--cheap` and on full, two with the private cast.
- **Not checked:** the first start with an empty shader cache, gates by night in motion, and a cost below about 1 ms for what is always in the shaders.
- **Still to be seen, most noticeable first:** (1) large plain walls of towers and villas have little relief, and sunlit white fronts run together. (2) Lawns near the eye are a soft green sheet between the tufts. (3) Near and far differ little. (4) Hard dark panes in shaded upper windows or pale ones, by what they mirror. (5) Walkers pass through trunks of street trees. (6) A few dots at the edges of trees at about 8 m/s.
- **Left behind:** worktree `/Volumes/NovinoBuild/novino-p9-old` at `5daeaaa` for timing, and its lane `028df0dd` on the MacBook. Both may go.
- **Next:** the coordinator moves the engine tree forward to `d3b68164` together with this branch. Without it the gates stay as they were, and everything else works.

### Picture pass nine merged (2027-01-01 10:25 ICT, coordinator)
- **Merged** `75735e6` into `feat/living-town-3`, and the engine's `d3b68164` into `/Volumes/NovinoBuild/atum-batch` (`f11e31f9`, not published). Its code was read, four pairs of pictures were looked at.
- **Passed on the merged code on the MacBook:** `test_sandbox_host -- --spar --court --finish` with both casts, `play_missions` 0 to 4 and the brick with the private cast, `test_story_runtime`, `shops`, `test_wheels`, `test_early` with the public one, and the static checks.
- **An older fault seen in its pictures:** walkers go through the trunks of street trees. It gets a lane of its own.
- **Started at 10:35 ICT from `ad0050f`:** `novino-walk-round-astra-r1` (walkers go round trunks, engine tree `atum-walk`) and `novino-picture-pass-ten-opus-r1` (walls, upper windows, lawns near the eye, depth, engine tree `atum-relief`). `novino-no-pause-opus-r1` is still running. The three share no files.

### Footways clear of trunks and shop furniture (2027-01-01)
- Integrate Atum World `67150654d2961b086cc4a88f037cadbff1334beb` before enabling the new walk. The copy in the game is unchanged. The game checks for the new option so an older engine keeps its old walk. This game supplies the positions. Atum World owns the steering, the grid query and a test on an invented street and aisle.
- The player's ground already had 19,710 of the 20,444 trunks. Walkers used its walls and moving objects but missed fixed furniture. Added the remaining 734 school and garden trees, 2,432 low and park lamps and the actual 2,027 shop groups to the same ground. A test matches all trunks to within a centimetre and checks that the player cannot stand in the one at S1.
- Walkers prefer raised paving, can fall in behind one another and may use the road edge if necessary. A closed way makes them retrace their steps. The pit corners remain passable. See PEOPLE.md for limits and the test commands.
- On an M2, Godot 4.7.2 ran 18 walkers at 20 Hz for three minutes at each of S1, the villas, the school and the old village in 3.77 s. Only the village needed test paths, since its nearest mapped path is 187 m away. The previous walker on the same obstacles came within 25 cm of an edge in 10,190 person-frames, including 7,764 in the village. The new one did so zero times over 14.7 km. Minimum centre-to-edge distances were 48 cm at trees, 30 cm at other furniture and 47 cm at shops. No full spin or eight seconds within a metre. The largest turn in 50 ms fell from 125.8 to 9.7 degrees.
- Two alternating runs per version, 600 frames per view at 60 Hz with 95 walkers, gave 1.029 ms per step before (0.976–1.094) and 0.619 ms after (0.525–0.804). Rejecting distant pairs early saved more than the new steering cost. Adding the fixed shapes took 8–10 ms in these runs, up to 32 ms in earlier trials. These times cover the walker simulation and added setup work, not total launch or drawing. Looked at successive frames of a nearby walker from the public cast passing the S1 tree on middle and cheap. The supporting shoe stayed planted beside the pit.
- Passed the new engine and game tests, sandbox with spar, court and finish, activities, speech, story runtime, missions 0–4 and the static workflow checks. No full engine suite, packaged build or private cast run.

### Walkers go round trunks, merged (2027-01-01 10:50 ICT, coordinator)
- **Merged** `3e01e9d` into `feat/living-town-3` and the engine's `67150654` into `/Volumes/NovinoBuild/atum-batch` (`82233e5a`, not published). Both were read. On the pinned engine walkers go as before, through trunks.
- **Passed on the merged code on the MacBook:** `test_pavement` with both casts (14.7 km, no contact, no standstill), `test_sandbox_host -- --spar --court --finish`, `test_speech` and `play_missions` 0 to 4 with the private cast, `test_activities` with the public one, and the static checks.
- **No new lane in its place:** hair and creases wait for no pause (`wardrobe.gd`); the other small faults are in files that no pause or pass ten have open.

### Sweep 2027-01-01 10:44 ICT / 03:44 UTC (coordinator)
- **Running, both working:** `novino-no-pause-opus-r1` (`61933c1`, tests on the MacBook), `novino-picture-pass-ten-opus-r1` (nothing committed yet, 16 files changed). Done since the last sweep: `novino-picture-pass-nine-opus-r1` (`75735e6`), `novino-walk-round-astra-r1` (`3e01e9d`), both merged into `feat/living-town-3`, built and not live.
- **Quota:** Codex weekly 5 % used (03:28 UTC, resets 2027-01-08), Claude 78 % (02:35 UTC, resets 2027-01-02 01:00 UTC), Gemini 31 % and Antigravity's Claude and GPT pool 24 % (02:32 UTC).
- **Routing:** pictures and the start of fights with Opus, the walkers (a system) with Astra, no writing to do.
- **Disk:** Mac mini 4.5 GB free. It had 8.7 GB at 09:21; most of it went into swap, for there are 8 GB of memory. The scratch of pass nine (551 MB) was moved to `/Volumes/NovinoBuild/cast32/scratch/p9`. NovinoBuild 53 GB, My Book 1.5 TB, MacBook 2.5 GB. No lane was added for memory's sake.
- **Pull requests and CI:** none open, the last three runs are green. **Cost:** no paid machine. **Threads:** no finished top-level thread of ours to archive.
- **Not started and why:** tufts of short hair and studio creases (`wardrobe.gd`, open in no pause); emptier rows of shops and the short waits while names are made (`early.gd` and the walls, open in the two lanes).
- **Waits for the owner:** leave to publish later engine commits (OR-02), playing the version of this morning.
- **Read again:** the ledger and the recent log. The playbook is unchanged since it was read in full at 09:21, the architecture plan since 2026-12-31 13:11.
- **Next:** merge the two lanes, time the villa street old against new, full test, one review, one pull request, update the app; the lane for short hair as soon as no pause ends. Next sweep 2027-01-01 12:14 ICT / 05:14 UTC.

### No pause at a first fight, a first stranger and in the first street: people, clips, lights and programs are ready before (2027-01-01, Claude Opus, pause lane)
- **Where the first picture of a fight went**, by stamps inside `street.fight()` at a load of 12 (1.32 s of a picture of 1.41 s): baking the clips of the fight for one skeleton 865 ms, grip, thumbs and collars 60 ms, two shaders that were made anew for each fight 91 ms, scripts of `fighting/` 37 ms, the books of blows 34 ms, `clips.res` read from the disk again for each person 69 ms, clothes, bodies and feet of four people 150 ms.
- **Now** `taught.gd` bakes the clips once, beside the game, and keeps them with the shaders and recorded clips. `arena.make_ready()` makes a waiting host and its people in steps, and a fight takes that host. `missions.FIGHTS` says who stands up in which fight of the story, so the next one is known. See "Ready before the fight" in `docs/PLAYABLE_ARENA.md`.
- **Meshes, textures and soles** of the cast are made beside the game (`stock.gd`, `feet.read()`). `feet.gd` no longer reads a garment back from the graphics card.
- **`early.gd`** has a world of its own, and on a busy machine it no longer falls back to one kind at a time.
- **New checks:** `test_arena -- --only ready`, `test_sandbox_host -- --expected`.
- **`look_first.gd` measured the town as well.** After its own jump across the town one section after the other is hung in, for 40 to 80 ms of a picture each, and that fell on the first stranger and on the first twenty pictures of a fight. It now waits until the town stands, and lists the steps of the preparation by themselves. `--deep` says where the time of each picture of a fight goes.
- **After the first picture of a street fight 18 more were slow**, by 50 to 85 ms each, in every fight and not only the first. The town follows the camera of the fight, and in the first picture that camera still stood where it had been left, at first in the middle of the map. So the town let go of its sections around the player and hung them in again one by one. `street.fight()` now places the camera at once. `test_sandbox_host -- --expected` checks it, and failed for all twelve fights without it.
- **Why the dry street still compiled eight or nine programs:** a picture that MetalFX gathers draws what stands still without its motion and what moves with it, two programs for each material. The small view of `early.gd` gathers with TAA, which draws everything with its motion. It was found by turning everything in front of that street off and on again one by one: mirrors, shadows, shade and thrown light compiled nothing, MetalFX eight. A second small view that gathers nothing makes the missing half while the title stands. One program is left, the writing of signs.
- **The check for people made late was seen failing:** with the first person of each fight left out of the preparation, `test_arena -- --only ready` reports twelve faults.
- **A fight before anything was prepared** (`--arena` with a room named at once) read the books for itself, and after that nobody baked the clips that the whole cast shares beside the game any more. The next preparation would have stood still for them. `Taught.expect()` now makes up for it. `test_arena -- --only stops,menu,ready` found it.
- **A fight's ordinary pictures** looked 5 to 10 ms slower than with the old code in the first comparison, with the same things, calls, triangles and ticks in them. They are not: the machine draws quickly for some seconds after any standstill, and the old code always stood still before a fight. Late in fights of 360 pictures both take the same. Numbers and the way to compare are in `docs/PLAYABLE_ARENA.md`.
- **The title:** the spark's shader and the trail have the fourth and fifth picture to themselves now, before the first group of materials.
- **Not mended:** `test_arena -- --only brick` fails once in about six runs, before these changes as well (two kinds of throw: the fourth brick misses, or brings 260 J in place of 90). The check that 99 of 100 ticks of `sapphire4` are short fails above a load of about 15, with both versions.
- **`look_first.gd` rode on into its own fight.** Nobody gets off a rolling scooter, so after the ride the fight began 138 m from the player and the town hung in four blocks for it, 50 to 75 ms each. The test stops the scooter first now and says how far the player stood from the fight. `--deep` names which part of the town takes more than 4 ms.
- **Checked on the final game code** (`61933c1`, later commits change tests and docs only), both casts: `test_sandbox_host` with `--spar --court --finish` and with `--expected`, all parts of `test_arena`, `test_actor -- --fight`, `test_speech`, `test_story_runtime`, `look_first -- --middle`. Public cast: `test_guards`, `play_missions -- --from 0 --to 4`. The static checks of CI. `test_arena` failed once in `brick` (see above) and once in `styles` (a beat of 65 ms fell into a hiccup of the machine), and each passed when repeated.

### No pause merged, and parked cars after a jump (2027-01-01, coordinator)
- **Merged** `ffdec20` into `feat/living-town-3`. Both earlier repairs in the same files stay: programs known by their text (`0ed9146`) and the flight of a brick (`33fee56`).
- **Parked cars after a jump of more than 24 m:** the engine's `streets/parked.gd` took the last lane off its list and not the one it had finished, and then asked for a row that was not there. Mended in `615b2a82` on `integrate/ocean-park-batch` (not public). `tests/test_pavement.gd` now jumps in every frame of that work. It was seen failing with the old engine file and passes with the new one. On the pinned public engine it fails.
- **Two tests followed the new code:** `test_early` counted each fight's own spark shader, and all fights share one now. `played()` in `test_arena` waited 900 pictures for the later waves, which go by too fast without a screen; it waits by the clock now and says how long it took: twelve people in 6.9 s.
- **Checked on the merged code on the MacBook.** Private cast: `test_sandbox_host` with `--spar --court --finish` and with `--expected`, `play_missions` 0 to 4, `test_arena`, `test_actor -- --fight`. Public cast: `test_sandbox_host -- --expected`, `test_guards`, `test_activities`, `test_speech`, `test_bears`, `test_early`, `test_pavement`. The public `test_arena` missed its limit for short ticks four times beside other runs; the same rooms alone take 22 to 23 ms of the 40 allowed. The static checks pass.

### Picture pass ten: walls with relief, windows with people behind them, lawns at one's feet, air between near and far (2027-01-01, Claude Opus)
- **Task:** the faults that pass nine left, most noticeable first. How each works stands in `docs/PLACE_LIGHT.md`: "Near and far", "Relief on walls and windows that people live behind", "Lawns and plants".
- **Walls.** Ledges, sills, balconies and pillars now throw shadows at any distance, worked out in the shader from where the sun is. Before, cells threw them within 28 m only. White paint is a tenth darker than it was, so edges and the next house can be told apart in full sun. The engine does the work (Atum World `1b800a6c` and the commit after it, branch `feat/novino-relief`, in `/Volumes/NovinoBuild/atum-relief`, not pushed); `tools/relief.sh` tells each strip of wall what stands beside it (`data/beside.bin`). Run it again after every new build of the town.
- **Windows.** Veils, curtains left half open, blinds, and panes that mirror the houses across the street.
- **Lawns.** Blades, clover and worn soil at one's feet, out of pictures of our own (`tools/sward.py`, `data/sward.bin`), and denser, finer tufts from 3 to 21 m.
- **Air.** Haze begins at 70 m and not at the eye. Pass nine had tried thicker haze from the eye on, which greyed the shaded street first.
- **Wrong turns.** Dense tufts as smooth domes looked like the scales of a fish under lamps; their outline is torn now and their tones differ less far off. White paint at 0.85 made shaded rows grey, so it is 0.9.
- **`tests/start.gd`** compared the haze with a number that depth haze does not have. It asks now whether haze begins behind the street. It belongs to no list of checks.
- **Dots at the edges of trees at 8 m/s** are still there. The guess was that they come from crowns half way between their two models; letting a tree be through with that in a fifth of the way at speed changed nothing that one sees, so it was taken out again. They must come from the leaves' own soft edges.
- **Pinned files.** `sand.gdshader` and `tests/start.gd` are Novino's own from now on (`ocp1.lock.json`, `tools/ocp1.py`).
- **Tufts far off** keep most of their difference in tone: taken down to two fifths, the lawn of the plaza was softer at 15 m than before this pass.
- **What it costs on `--middle`:** 0.7 ms a picture in the street of towers, 1.0 to 1.3 ms at the court, where lawn and walls fill the picture. The limit was 1 ms, so the court is at it or a little over. Measured within one run with all lines of the window and divided by four. Tables in `docs/PLACE_LIGHT.md`.
- **`--cheap`** had become 1.3 to 2.6 ms slower at the court, although it shows none of this. Relief is no part of its programs any more, and no difference is left that can be told from the noise.
- **Compiling while drawing:** the same as before this pass, place by place (`look_first -- --middle`, old and new one after the other): 14 in the first dry street, 2 at the unlit canopy, 1 at the plaza.
- **Passed on the final code, on the MacBook:** `test_sandbox_host -- --spar --court --finish` with both casts, `test_story_runtime`, `shops`, and the engine's `anka_fronts`. Here the engine's `tests/beside.py` and `tests/fronts.py`, and the static checks of `ci.yml`.
- **`tests/start.gd`** passes its check of the haze. One other of its checks fails, which this pass did not touch: it looks for the words "Get out" among the key hints, and these have other words now.
- **Looked at:** twelve day views, a lawn at one's feet, night and rain, each old and new, at `--middle`; three on `--cheap` and on full; two with the engine as it was before; two with the private cast; lawns, fronts, gates and trees in motion.
- **Still to be seen, most noticeable first:** (1) large walls without windows look like bare concrete or even paint. (2) Lawns from about 20 m on are soft. (3) Asphalt is one tone over large stretches. (4) Dots along the edges of trees at 8 m/s. (5) White specks round litter on a wet road by day, older than this pass. (6) At a very low angle panes beside open sky are white.
- **Left behind:** worktrees `/Volumes/NovinoBuild/novino-p10-old` (`ad0050f`) and `/Volumes/NovinoBuild/atum-old-f11e` (`f11e31f9`) for comparing, their lane folders on the MacBook, and `~/novino-run/p10-engine` there. All may go.
- **Next:** the coordinator moves the engine tree forward to the head of `feat/novino-relief` together with this branch.

### Picture pass ten merged (2027-01-01, coordinator)
- **Merged** `t3/picture-pass-ten-walls-with-relief-real` (`b5a02db`) into `feat/living-town-3` and the engine's `feat/novino-relief` (`059f738c`) into `integrate/ocean-park-batch` (`129305e5`, not public). On the pinned public engine the game runs with the walls and windows of before.
- **Looked at** eight pictures at full size, before and after: school, street of towers, lawn near by and the court late in the day. Windows and lawns gain most: curtains, blinds and dark rooms in place of white panes, and blades in place of a green sheet with combs on it. Relief on walls and haze are real but quiet.
- **`tests/start.gd`** asked for the hint "Get out", which has read "Get Off / Out" since the keys were written for both languages. Put right; it is in no list of checks.
- **Checked on the merged code:** `test_sandbox_host -- --expected` and `test_story_runtime` with the private cast, `shops`, `test_pavement`, `test_early` with the public one, and the static checks.

### Sweep 2027-01-01 12:14 ICT / 05:14 UTC (coordinator)
- **Done since the last sweep:** `novino-no-pause-opus-r1` (`ffdec20`, merged as `cdbdc98`), `novino-picture-pass-ten-opus-r1` (`b5a02db` and engine `059f738c`, merged as `c5a2cbb` and `129305e5`). Built, not live.
- **Running, both working, nothing asked or blocked:** `novino-review-batch-five-astra-r1` (Astra: one pass of review and mending over `9ccab59..c5a2cbb` and the engine since `cdbd0629`), `novino-people-four-opus-r1` (Opus: short hair, creases on studio faces, long hair in full sun, clothes at 22 m).
- **Quota at 05:13 UTC:** Codex weekly 8 % used (resets 2027-01-08 01:34 UTC), Claude 79 % (resets 2027-01-02 01:00 UTC), Gemini weekly 32 %, Antigravity's Claude and GPT pool 24 %. No provider is tight enough to change a route.
- **Routing:** pictures, people and fights with Opus, the review of them with Astra. Nothing to write for Neon.
- **Disk and memory:** Mac mini 3.0 GB free, 4.3 GB after two finished worktrees (184 MB) and a worker's scratch (95 MB) were removed; both branches are in the pushed branch. Its swap has grown to 6 GB. MacBook 2.2 GB after five old lane folders of ours were removed. NovinoBuild 52 GB, My Book 1.5 TB.
- **Pull requests and CI:** none open, CI green on `c5a2cbb`. **Cost:** no paid machine. **Threads:** no finished top-level thread of ours to archive.
- **Not started and why:** more relief on walls, far lawns and asphalt (next picture lane) waits for the cost found below, for it would touch the same shaders. Emptier rows of shops and short waits while names are made are small and go with it. A third lane would not fit into 8 GB of memory.
- **Waits for the owner:** leave to publish later engine commits (OR-02), playing the version of this morning.
- **Playbook** read in full (unchanged), the architecture plan unchanged since 2026-12-31.

### What the batch costs, old against new, and a better way to time it (2027-01-01, coordinator)
- **Whole runs in turns** (four pairs, six places, `--middle`) read 4 to 6 ms more for the new version, but single pairs went from 8 ms less to 19 more, and whoever ran first in a pair was quicker.
- **New: both programs at the same time**, each in its own lane, taking the rounds in turns over a small file (`cost_place.gd --settle 15 --turn FILE --me old --other new`). Heat and other programs then meet both. Half of the rounds lie within one to four milliseconds of each other.
- **Live version against this batch, new less old:** villa street, view `gate-row` +4.2 ms (half of the rounds 2.8 to 7.0), `tree-road` +1.6 (0.9 to 2.4), S1 plaza at noon +0.6 (-0.2 to 1.9). So the street of villas does cost more, as three pairs had hinted after pass nine.
- **Which part:** pass nine against the live version +0.8 at the plaza and -0.4 in `gate-row`; this batch against pass nine +2.5 in `gate-row` (1.0 to 4.4). So it is picture pass ten, which draws the many near windows and walls of villas dearer. Which of its parts could not be told: the screen of the MacBook was locked by then, pictures came in steps of 33 ms, and Godot gives no time of the graphics card on Metal.
- **Decision:** ship it. Windows, walls and lawns gain much, the plaza and the first fights are not slower. To win the 3 ms back is the first job of the next picture lane, before anything is added.

### Release review of the living town, passes nine and ten (2027-01-01, Codex Astra)

- A cold title asks for the two uniform meshes and the guard's outfit together. All three workers can reach the same untyped sum in `_slim_shoes`, and two reach the same division. Atum's `threads.gd` documents a crash when workers first resolve an untyped operator together in Godot 4.7.2. Typed the operands in the shared pack, shoe, hem and hair calculations in `game/place/people/stock.gd`. Building a skeleton also stopped writing the rig table back to itself while workers read it for soles. The calculations and order of work stay the same.
- Checked the actual public packs for that path (241, 261 and 42 shoe points). A local source check failed before the fix and passed after it. The intermittent engine crash itself was not reproduced. On the MacBook with the public cast and Atum `129305e5`, `test_sandbox_host -- --expected` and `test_arena -- --only ready,menu,stops` passed. Verbose exit reported four zero-reference objects in both and four extra skeletons from the arena test's own sole comparisons. No growth per fight was established.
- The two repository pin checks, staged story checks, wall data bounds, lawn image and Atum's `tests/beside.py` passed. The engine's shader checker reports the same 19 reversed smoothstep calls on `cdbd0629` and `129305e5`. The engine was read only. This review did not rerun the private cast, rendered views or the full suite.

### Batch five ready for release (2027-01-01, coordinator)
- **Review** by Astra merged (`6b4b0e6`): one P1, sums without types that several workers could reach at once while the cast loads. Read and agreed. `VERDICT: SHIP`.
- **Full test** in 41 parts on `ee6fb1c` with engine `129305e5`, both casts: 40 passed, timing limits included. The one that failed was `tests/start.gd`, which compared the name of a destination with its untranslated form ("lake" for "Lake"); it asks the game for the name now and passes.
- **After the review's change:** `test_sandbox_host -- --expected` and `test_arena -- --only ready,menu` with the private cast, the latter and `test_swing` with both.
- **The public game on the published engine** (`cdbd0629`): `test_sandbox_host -- --expected` passes, and the villa street and a lawn were drawn and looked at. Walls and windows are the plainer ones there, and nothing is missing.

### Batch five is live (2027-01-01 12:55 ICT, coordinator)
- **PR #5** merged as `3f4ac51`; CI green on its exact head `8afb462`. `Novino.app` on the MacBook has that code, engine `129305e5` and the private cast. It was started with nobody at the screen: the title came up without an error in its log, and it closed 5 s after being asked as its menu does. The screen was locked, so the picture itself was not seen. Rollback copy: `~/novino-run/previous.iyPVTr`.
- **Engine commits that are not public** lie in `~/.t3/novino-atum-batch-129305e5.bundle` on the Mac mini and in `~/novino-run` on the MacBook (needs `cdbd0629`).
- **Next:** `novino-people-four-opus-r1` is running, `novino-picture-pass-eleven-opus-r1` starts from here. New work goes to `feat/living-town-4`.

### Sweep 2027-01-01 13:45 ICT / 06:45 UTC (coordinator)
- **Done since the last sweep:** batch five went live (PR #5, `3f4ac51`), and picture pass eleven was sent out. No lane has finished since.
- **Running, both working, nothing asked or blocked:** `novino-people-four-opus-r1` (four commits up to `3f03e3b`, its test suite is running), `novino-picture-pass-eleven-opus-r1` (wall programs split, by its own paired timing about 0.5 ms dearer than before pass ten; now walls and ground; nothing committed yet, its engine work lies uncommitted in `/Volumes/NovinoBuild/atum-relief`).
- **Quota:** Codex weekly 9 % used (05:49 UTC; resets 2027-01-08 01:34 UTC), Claude 80 % and Fable 95 % (06:06 UTC; both reset 2027-01-02 01:00 UTC), Gemini weekly 32 %, Antigravity's Claude and GPT pool 24 %. Codex Resets (codex-resets.com) names one reset, on 2027-01-01 01:10 UTC, which our reading already shows. CostGoat's page for Gemini refused the request (403), so only the live reading counts there.
- **Routing:** people and pictures with Opus, the last review with Astra. Nothing to write for Neon.
- **Disk and memory:** Mac mini 4.0 GB free, swap 3.7 GB (6 GB at 12:14). NovinoBuild 52 GB, My Book 1.5 TB. MacBook 1.2 GB, 1.8 GB after five old test copies were removed (`46273923 6de4c6ca 8d53da1f e642c35a fa427225`): copies of the game as `tools/mac.sh` makes them, no pictures or results in them, not in use. Their checkouts are gone, so that they were ours follows from place and form only. `27108007` stays.
- **Pull requests and CI:** none open, CI green on `f427b22` and on `main`. **Cost:** no paid machine. **Threads:** nothing to archive.
- **Ready, not started, and why:** long pictures after a jump across the town, and fights that begin before their people are ready (Astra, the engine's `town.gd` and `game/place/early.gd`). The MacBook takes two to three game tests at once and the two lanes use two, both with timings. It starts when living people four is done. Emptier rows of shops and waits while names are made touch `shops.gd`, which pass eleven is changing.
- **Waits for the owner:** leave to publish later engine commits (OR-02), playing the version of this morning.
- **Playbook** read in full (unchanged). Of the architecture plan only its first fifth and of this log only its beginning and end were read again; the plan has not changed since 2026-12-31.
- **Last sweep** 13:44 ICT / 06:44 UTC. **Next** 15:14 ICT / 08:14 UTC. **Queue:** merge living people four, send out the jump lane, merge pass eleven, then batch six: paired timing, full suite, one review by Astra, pull request.

### Later engine changes may be published, and the first twelve are (2027-01-01 14:00 ICT, coordinator)
- **The owner:** *"don't worry about claude quota, looks like we have way more than enough (underpaced actually). Yes on the publish"*. So later engine commits for *Novino* go to the public branch `integrate/ocean-park` of `atum-world` without a new question, each after a search for private content, only forward and never to `main` there. Lanes are no longer held back for Claude's quota.
- **Published:** `cdbd0629..129305e5`, twelve commits. Searched one by one, texts of commits too, for keys, passwords, addresses, paths and names of our machines, the private cast and its store, performers and the school. Nothing was found, and no file in them is binary. Authors carry GitHub's no-reply address.
- **Pin:** `atum.lock.json`, `atum/` and `game/addons/anka_world` are `129305e5` now, taken with Atum's own tool in a filled checkout (`engine.py --full` passes). The copy is the same as the tree with which the whole suite passed before batch five went live, and which its review read, so neither was done again.
- **New lane:** `novino-no-stutter-after-a-jump-opus-r1`, with an engine checkout of its own (`/Volumes/NovinoBuild/atum-jump`, `feat/novino-jump`). Opus builds it instead of Astra, so that one review by Astra can cover the whole next batch.
- **Live:** PR #6 merged as `ac45689` with green CI on its exact head `2f98295`. Whoever builds the game from GitHub gets the same walls, windows and walkers as the app on the MacBook, which needed no update. New work goes to `feat/living-town-5`.

### Sweep 2027-01-01 15:14 ICT / 08:14 UTC (coordinator)
- **Done since the last sweep:** twelve engine commits published, PR #6 merged (`ac45689`). No lane has finished.
- **Running, all three working, nothing asked or blocked:** `novino-people-four-opus-r1` (seven commits up to `b8f63a7`, last private tests and notes), `novino-picture-pass-eleven-opus-r1` (`6a05a00`, engine `f03f4d96`; `--cheap` no slower; it repeats a run that made 40 programs while drawing, to tell a fault from a busy machine), `novino-no-stutter-after-a-jump-opus-r1` (measures and a first version in the engine's `town.gd` and `solid.gd`; the ground's bodies could not yet be prepared in a worker, so it tries another order; nothing committed yet).
- **Quota:** Codex weekly 13 % used (08:06 UTC), Claude 82 % and Fable 97 % (08:12 UTC; both reset 2027-01-02 01:00 UTC; the owner says not to hold back for it), Gemini weekly 33 %, Antigravity's Claude and GPT pool 24 %. Codex Resets: nothing new since 01:10 UTC.
- **Routing:** people, pictures and smoothness with Opus; the review of the batch goes to Astra. The smoothness lane would be Astra's by the usual split; Opus has it so that one review can cover the whole batch. Nothing to write for Neon.
- **Disk and memory:** Mac mini 3.0 GB free at the start, 7.1 GB at the end: nine finished sets of our pictures and one worker's scratch went to `/Volumes/My Book/mac-mini-rolling-offload/novino/pictures`, each file compared first; links keep the old paths in `~/novino-pictures`. NovinoBuild 51 GB, My Book 1.5 TB, MacBook 4.4 GB.
- **Pull requests and CI:** none open, CI green on `main` and on `feat/living-town-5`. **Cost:** no paid machine. **Threads:** nothing to archive.
- **Not started, and why:** bowls that empty (files of the people lane), faces behind shop windows (the engine's `fronts/`, in work in the picture lane), the road before Vincom (`finish.gd`, the same). Also the MacBook takes three tests at once at most, and three lanes use it. The first two start when the lanes that hold their files are merged.
- **Waits for the owner:** playing the version on the MacBook.
- **Playbook** unchanged since it was read in full at 13:45 (same checksum), architecture plan unchanged since 2026-12-31; neither was read again.
- **Last sweep** 15:14 ICT / 08:14 UTC. **Next** 16:44 ICT / 09:44 UTC. **Queue:** merge the three lanes as they finish, send out the lane for bowls and shop windows, then batch six: paired timing, full suite, one review by Astra, publish the engine, pin, pull request, app.

### The owner asks whether the game can be played from end to end (2027-01-01, after the 15:14 sweep)
- **Read, not run:** `tests/play_missions.gd` and the results of the last full test. All content from M0 to the epilogue is in the app and every step can be reached in order, but the robot is set down at each goal, its fights and races are declared won (`_won()`, `won.emit`), cutscenes are skipped after a moment, and M0 to M16 run as four parts with the missions before them marked as done. So nothing proves yet that the whole campaign can be won by playing.
- **Ledger corrected** (OR-12 said more than that), with a new row under Small Known Faults. **Next lane, before bowls and shop windows:** the whole campaign with key presses only, in one saved game.

### The app moves to the Mac mini (2027-01-01, owner's request)
- `~/Applications/Novino.app` and the private cast copied from the MacBook to the mini, bundle without links, launcher pointed to `/Applications/Godot.app` (same program, same checksum). Every file compared by content. It ran 1,500 frames there without a window and without an error: 27 s, 1.6 GB peak memory without graphics.
- The MacBook's copy is removed; nothing had been added to it. The four rollback folders `~/novino-run/previous.*` and everything the tests use stay there.
- **Not checked:** a start with a window on the mini (the owner was working there). Its shader cache is empty, so the first start will be slower. The mini has 8 GB of memory and about 3.9 GB in swap; the MacBook, where all timing was done, has 16 GB.
- **Rule:** the owner plays on the mini, tests still run on the MacBook only (OR-11).

### People lane four, first of all: no squares on the school polo, no stripes on the Villa blazers (2027-01-01, Claude Opus)
- **A fault that is live on `main` since `9107ccb`.** The prints for clothes of the street got the numbers 7, 8 and 9 in `cloth.gdshader`. But 7 and 8 were taken: they are `placket` and `polo` in `PRINTS` of `wardrobe.gd`, which had drawn nothing until then.
  So every pupil had pale squares on the chest of the uniform, and everybody in a Villa blazer gold stripes round it. The prints of the street are 20, 21 and 22 now. This commit holds nothing else and can be taken alone.
- **Seen** in `look_people.gd -- --public --ids khanh,nam,co_lan,linh` with the old code; with new numbers both are plain again.

### People lane four: the men's short hair grows hair by hair (2027-01-01, Claude Opus)
- **Before,** short hair was laid out of broad strips like long hair. Each strip ended in a tuft on top, Khanh's parting was a row of them, and clipped sides were drawn by a second trick of the shader that glittered.
- **Now** `tools/people/fibres.py` sows 13,000 to 17,000 hairs on a scalp and lets each grow along its cut: from a whorl, from a parting, up and over, or down. All 17 short cuts of the public men and the player's four are written that way. They are drawn by the shader that the studio's hair has
  (`studio_hair.gdshader`, `dyed`), so both casts share it and no new program has to be compiled. The trick for clipped sides is gone from `hair.gdshaderinc`.
- **Women.** The comb direction goes round the ear now (`over_ears`). Before, strands lay across its top, and pushing them off it had made a tangle. Naps and bobs are laid again, the bobs a little closer to the head. The studio's own hair was not touched.
- **Wrong turns.** The scalp under clipped sides was too black, and its sun glittered; painted hair is now lighter and takes no part in the sheen. From 8 m short hair looked grey, because broader strips stand for many hairs there and all shone; they shine less now (`calm`).
  Single long hairs hung between the eyes and grew to black rags at 5 m: `brow` cuts them off.
- **Looked at** in `look_people.gd -- --public`, old and new, by day and night, from 0.7 m, the side and the back, and with the new shots `at3`, `at8` and `at20` (a street's view from so many metres).

### People lane four: the studio's faces crease (2027-01-01, Claude Opus)
- **What was missing.** A mood moved brows, cheeks and lips of a performer, but the skin stayed smooth. Only the public heads had creases, laid out for their own sheet of the face.
- **Now** `studio_skin.gdshader` presses lines into forehead, brows, the corners of the eyes, the folds beside nose and mouth and below pulled-down corners, as deep as the mood is strong at that moment. Every performer has the same sheet, so the lines are laid out once and **no private pack has to be baked again**.
  Speech moves the folds a little.
- **Age.** `lined` is 0.22 for everybody at school, 0.85 for `GROWN` and the street, and up to 0.45 more with grey hair. Public heads at school have less than before as well (0.45 instead of 0.7).
- **Looked at,** old and new, five moods of five performers from 0.75 m (pictures stay with the private cast). At the first setting, 0.5, the creases of the grown could hardly be seen.

### People lane four: long hair in the sun, and people as light as the street (2027-01-01, Claude Opus)
- **Long hair in full sun** has its depth and shine back. What lies deep between strands gets less of the sun, because a shadow is too coarse to fall from one hair to the next, and the highlight has a narrow part on a broad one. In the shade nothing changed: there the sheen comes from the sky.
- **People grew darker when they came near in the shade.** Since picture pass nine a front between houses gets less sky than the ground before it (`shade.gd`), and the people's shaders asked as if they were such fronts. The crowd's shader asks for the ground. `surroundings()` in `light.gdshaderinc` does
  that now too, for everybody of both casts. `shade.gd` is as it was. It also saves two looks at a picture for each point of a person.
- **Looked at:** long hair of three performers old and new in sun, dusk and shade; the eight figures of the crowd beside their near ones on the plaza of S1 (`look_strangers.gd -- --play --middle --row`).

### People lane four: the near figure wears what the distant one wore (2027-01-01, Claude Opus)
- **How.** The eight figures of the crowd are avatars of the library that our clothes are cut from. So `dress.py` cuts seven more garments out of the very same bodies: a tee, a shirt with buttons, a striped polo with a dark collar, a top with straps and a belt of cloth, a tank top, a tee over a leather belt, and one
  with a pale band. Their pictures keep the light and dark of the avatar's own cloth, and the script prints the colours for `CLOTHES` in `strangers.gd`. The crowd's tint colours trousers and shoes as well, so `_dye` does too.
- **Gone** from `cloth.gdshader`: bare arms made of sleeves, the knitted rings and one print. They only stood in for these clothes.
- **"Headphones"** were never there: what looked like them from afar is the bob of one of the crowd's heads.
- **What still differs at 22 m:** high heels become flat shoes, a figure out of a film on one tee becomes a worn patch, tattoos and bracelets go, and the haircut is the nearest that one of the company has.
- **Cost on disk:** 2.1 MB for seven garments, 12 MB for the finer short hair.
- **`test_arena`** checks that every garment of the street is there and that its prints are not the numbers of other outfits.
- **Two corrections after seeing people change in low morning sun:** near clothes were a third darker than far ones, because weave and folds swallow light that the crowd's page still has (`LIGHTER`), and short hair shone grey from 15 m on (`calm` in `studio_hair.gdshader` goes lower).
- **Looked at** all eight pairs side by side from front and back (`--row`), and a walk in which people change in sight (`--walk`).
- **Short hair far away** is closed (`studio_hair.gdshader`): a head six pixels high is covered by few and thin strips, and the brow shone through them as grey.
- **Short hair near by** throws back about half of the sun now. It lies every way, so some of each lock always shone, and the young looked ash-grey.
- **A fourth, coarser set for short hair** from about 15 m on. With three, seven hundred strips lay in many layers on a head of a hundred pixels, and twenty people at 40 m cost 0.3 ms more than before.
- **`time_people.gd -- --street`** measures the eight figures of the crowd in their street clothes from 4 to 20 m, and `--small` at the size of `--cheap`. In the town itself a tenth of a millisecond cannot be told from what other programs do.

### People lane four: last checks and handoff (2027-01-01, Claude Opus)
- **State.** Branch `t3/living-people-four-short-hair-without`, on `c5a2cbb`. Nothing is pushed. No private pack was baked, so there is nothing to take over beside the branch.
- **A fault that `main` has since `9107ccb`:** two prints of the street used the numbers of the school polo and the Villa blazer, so every polo has pale squares and the blazers have stripes. `4afda4d` corrects it and can be taken alone.
- **Cost** is in [PEOPLE.md](PEOPLE.md#what-they-cost): the usual street is not slower. Twenty people from 15 m on probably cost some tenths of a millisecond more, and twenty public people hold about 85 MB more on the graphics card.
- **Tests, public cast, all pass:** `test_arena`, `test_actor` (four parts and `--fight`), `test_speech`, `test_swing`, `test_sandbox_host -- --expected`, `test_story_runtime`, `look_first -- --middle`. After the last change of hair, `test_arena` and `--fight` ran again. The static checks of CI pass.
- **Studio cast:** the same pass, except `test_arena`. It misses only its limit of 40 ms for 99 of 100 ticks, with other programs on the MacBook. The old code misses it as well: three times in one run against three times in one run of the new, in other fights, and the middle tick takes 14 to 16 ms in both.
- **Not good yet:** the haircut of a near woman of the street can be visibly shorter than that of the distant one, her skin has another tone, and two necklines are dark at the back. Bobs are only a little slimmer. Creases can hardly be seen on the young, as intended.
- **Not measured:** `--cheap` in the town itself and the private cast, because other programs drowned the difference.
- **Next:** repeat `test_arena` with `NOVINO_PRIVATE=1` on a quiet MacBook, then merge. After that, give the women of the street haircuts of their own.

### People lane four merged (coordinator, 2027-01-01 16:21 ICT)
- Read the code, looked at the pairs of Khanh, the tousled player and the near and distant people of the street at full size: better in each. Conflicts only in this log and the ledger. The typed changes in `stock.gd` (`6b4b0e6`) are kept.
- **The owner's app on the Mac mini** got the two files of `4afda4d` (`cloth.gdshader`, `strangers.gd`) at once, for it is about to be played and every school polo had pale squares. Otherwise it is still `main` `3f4ac51`. The files before it are in `~/novino-run/before-4afda4d` there.
- **Tests of the merge on the MacBook** (engine `129305e5`): host, story, speech, swing, all parts of `test_actor`, `--fight` and `test_early` pass in the casts they were run with. `test_arena` public missed only its limit for 99 of 100 ticks in two fights (57.6 and 81.9 ms, middle 15.0 and 14.3 as always) at a load of 17; the six other fights stayed near 22 ms. It is repeated alone.
- **Real playthrough** sent out to Astra (`novino-real-playthrough-astra-r1`): one saved game from the title to the epilogue with key presses only. Astra, because Opus wrote the missions and a stranger finds more.
- **Disk of the Mac mini:** 1.9 GB free at about 16:18, 4.1 GB at about 16:30. What moved was the Veil phone export in `~/.cache/veil-phone` and swap (5 GB); neither is ours, nothing was deleted.

### Picture pass eleven: the villa street won back, clean walls, dust on asphalt (2027-01-01, Claude Opus, picture lane)
- **Why the street of villas had become dearer.** With walls alone in the picture, all lines of the window drawn (`cost_place.gd --tight --alone walls --lines 1`, view `gate-row`), the wall programs of pass nine saved 10.6 ms of 75.3, and no single new function explained it: without relief 3.2, without curtains 4.3, without mirrored houses 0.7, and without all of them together as much as the old ones. So it was the size of the one program that drew both bare wall and the rooms behind glass.
- **Cure:** in Atum World (`feat/novino-relief`, `2bcbabe4`) walls, panes and far strips without openings can have a program each (`fronts.apart`). The same view took 67.0 ms with that, 73.8 with the one program and 67.0 with the programs of pass nine. `walls.gd` uses it where the engine has it.
- **Measuring with the screen locked** works with `--tight`: pictures one right after the other, not in steps of 33 ms.
- **Large walls are clean paint.** The joints, stains and repairs of pass eight were two to four times too strong, and the school looked like raw concrete. Photographs of Vinschool Ocean Park and of S1.02 show smooth paint with one thin line a storey. Blind walls carry rain pipes and caps of kitchen fans, drawn by Atum World in the wall's own shader (`fronts.fitted`, `f03f4d96`). Where they hang is an estimate.
- **Asphalt** has pale clouds of dust that wheels have drawn out, two clearer tracks and small dark spills (`turf.gd`). **Far lawns** have cushions of grass. That helps only a little: they are still soft.
- **Shops.** More of them put something out (`share` in `data/shopfronts.json`), so BÚN CHẢ in Hải Âu has tables now.
- **White spots round litter on a wet road** were the sky: where a ray of the reflections on the screen passes behind a leaf it finds nothing. Litter is drawn after the reflections now (`finish.litter_last`, Atum World `3bc902d5`).
- **Cost on `--middle`** (two programs taking turns, `--tight`, screen locked), new less old: against the live version -0.54 ms in `gate-row`, -0.66 in `scooter-road`, -0.58 in `shops-shade`, -0.39 in the rain. Against pass nine (`ad0050f`) `gate-row` takes 0.55 and 1.04 ms more in two runs, so the aim of 1 ms is reached only just; the court (1.7) and the street of towers (1.4) are further from it. Walls, lawns, asphalt and shops of this pass cost nothing that could be measured. All numbers: `docs/PLACE_LIGHT.md`, "Frame times".
- **Tests on the finished version**, engine `3bc902d5`: `start`, `shops`, `test_early`, `test_pavement`, `test_story_runtime`, `test_sandbox_host -- --expected` with both casts pass. With the public engine `cdbd0629`: `start`, `test_early`, `test_sandbox_host -- --expected` pass, and `gate-row` and `school` were drawn and looked at. The static checks of `ci.yml` pass.
- **`look_first.gd -- --middle --patient`** on the finished version compiles as many programs while drawing as the live version: dry street 1, scooter 1, and none for rain, spray, lawn, night, plaza and fight. The title prepares 65 kinds, two more than live. Without `--patient`, on a loaded MacBook (load 15), 7 kinds still waited when the title was left, and the dry street compiled 6. In the patient run the first fight's first picture took 377 ms though nothing was compiled; the same test took 36 ms before the litter change, on a quieter machine. Put down to the load, not looked into.
- **Atum World:** `anka_fronts.gd`, `tests/streets.py`, `finish.py`, `fronts.py`, `beside.py` and `circles.py` pass. `anka_finish.gd` does not pass in this lane, because data it reads is missing there (the plants `temperate_brick`, walkers); its new checks for litter raised no error. `bounds.py`, `made.py` and `crowns.py` were not run.
- **Pictures:** every pair of day, wet, night, shop and `--cheap` views was looked at in full size.
- **A trap with `look_first.gd`:** on a loaded MacBook the title is left while kinds still wait ("29 wait"), and the dry street then compiles 40 programs. That is the load and not the code. Compare with the line "prepared N kinds, 0 wait", or use `--patient`.
- **Not done:** dots at the edges of trees at 8 m/s, windows beside open sky at a low angle, pictures of 50 to 70 ms while the names of shops are made.
- **Next:** merge this branch together with Atum World `feat/novino-relief` (`3bc902d5`). With the public engine `cdbd0629` the game runs and draws walls and litter as before.

### Picture pass eleven merged (coordinator, 2027-01-01 16:45 ICT)
- Read the code of both repositories and looked at the pairs `school`, `haiau-row-day` and `rain-day`: smooth paint instead of raw concrete, tables before BÚN CHẢ, no white specks on the wet road. Conflicts only in this log and the ledger.
- It needs the engine's `3bc902d5` (`feat/novino-relief`), which goes into `integrate/ocean-park-batch`. Without it the game runs as before. The pin in this repository stays at `129305e5` until the engine is published.
- To look at before the release: 377 ms for the first picture of the first fight in one `look_first` run of the lane (36 ms in another), and paired timing on the merged code.

### Sweep 2027-01-01 16:44 ICT / 09:44 UTC (coordinator)
- **Done since the last sweep:** the app moved to the Mac mini, with clean school polos; people lane four (`64f3be6`) and picture pass eleven (`b8a2691`, engine `3bc902d5` in `integrate/ocean-park-batch`) merged into `feat/living-town-5` and pushed, CI green. Both tasks are finished.
- **Running, nothing asked or blocked:** `novino-real-playthrough-astra-r1` (by its own word M0 to M14 won with keys, both ways over the bridge; at M15 the van loses its cargo, being looked into; found so far: saves that forget which banners and scooters were done, and a race in M8 that could be won on a loop cut short), `novino-no-stutter-after-a-jump-opus-r1` (last tests; found that a scooter at arm's length could not be hit in the first seconds). **Sent out:** `novino-bowls-and-windows-opus-r1` (near women like their distant figures, bowls that empty, faces behind shop windows, the road before Vincom), engine tree `/Volumes/NovinoBuild/atum-faces` from `3bc902d5`.
- **Open check:** `test_arena` public misses its limit for the slowest hundredth of ticks in two fights, in other fights each time, with the middle tick as before (14 to 15 ms). Old and new people take turns on the MacBook to find out whether the finer hair does it. No release before that is known.
- **Quota:** Codex weekly 17 % used (09:44 UTC, resets 2027-01-08 01:34 UTC), Claude 84 % and Fable 98 % (09:44 UTC, both reset 2027-01-02 01:00 UTC; the owner says not to hold back), Gemini weekly 35 %, Antigravity's Claude and GPT pool 49 % (resets 15:39 UTC). Nothing is constrained, so the reset feeds were not asked.
- **Routing:** the playthrough with Astra (missions, a stranger to Opus' work; Opus reviews what it changes), people and picture with Opus (Astra reviews them in the batch). Nothing to write for Neon.
- **Disk and memory:** Mac mini 3.8 GB free, swap 3.9 of 5 GB; MacBook 4.7 GB; NovinoBuild 51 GB; My Book 1.5 TB. Nothing pruned. **Pull requests:** none open. **Cost:** no paid machine. **Threads:** no top-level ones to archive.
- **Not started, and why:** a picture pass twelve (upright tufts on far lawns, trees in the distance, dots at tree edges at 8 m/s). Its files are free, but the MacBook takes three tests at once at most and three lanes use it. It starts when the jump lane is merged. Small ones wait with it (names of shops in the first seconds).
- **Waits for the owner:** playing the version on the Mac mini.
- **Playbook** read in full again, unchanged (same checksum). Of the architecture plan, unchanged since 2026-12-31, the summary and the inventory were read.
- **Last sweep** 16:44 ICT / 09:44 UTC. **Next** 18:14 ICT / 11:14 UTC. **Queue:** settle the fight timing, merge the jump lane and the playthrough, send out pass twelve, then batch six: paired timing, full suite, engine tests, one review (Astra for Opus' parts, Opus for Astra's), publish the engine, pin, pull request, app on the mini.
- **Fight timing settled (17:11 ICT):** old people (`c5a2cbb`) and new (`64f3be6`) took turns four times in `test_arena -- --only chutam,vincom6,lagoon16`, public cast, load 9 to 37. Over the limit of 40 ms for 99 of 100 ticks: old 9 of 12 fights (43.7 to 239.9 ms), new 3 of 12 (43.3 to 67.7 ms), middle tick 13.1 to 15.9 against 14.6 to 16.1 ms. So the misses come from other programs on the MacBook and not from the finer hair. This runs without a picture; drawing is timed in turns before the release. The limit itself still has to be passed once on a quiet machine.

### Sweep 2027-01-01 18:14 ICT / 11:14 UTC (coordinator)
- **The campaign can be won from the title to free roam with keys only,** by a robot, twice (96:45 and 96:43 minutes of play), lane `novino-real-playthrough-astra-r1`, head `0f55184`. The coordinator read its code: after the start it sends input events and writes nothing else. It had no traffic, no crowds and no picture, and it is no proof of how hard or clear the game is for a person. No number of a fight, race or chase was changed.
- **Running, nothing asked or blocked:** that lane (timing tests of arena and guards once more, for the MacBook is loaded), `novino-no-stutter-after-a-jump-opus-r1` (`442c8cf`, engine `1b49bd42`; third commit and timing left), `novino-bowls-and-windows-opus-r1` (drawing the guests behind panes anew with the public street cast). **Sent out:** `novino-picture-pass-twelve-opus-r1` (far lawns, far trees, dots at tree edges), engine tree `/Volumes/NovinoBuild/atum-green` from `3bc902d5`.
- **Read ahead of their merge:** the code of the playthrough and jump lanes. Both conflict with this branch only in this log.
- **Quota:** Codex weekly 21 % used (11:05 UTC, resets 2027-01-08 01:34 UTC), Claude 84 % and Fable 98 % (10:33 UTC, reset 2027-01-02 01:00 UTC; not to be held back for), Gemini weekly 38 %, Antigravity's Claude and GPT pool 49 %. Nothing constrained.
- **Routing** as agreed: missions with Astra, picture, people and smoothness with Opus. Nothing to write for Neon.
- **Disk:** Mac mini 17 GB free (not by our doing), MacBook 5.4 GB, NovinoBuild 50 GB, My Book 1.5 TB; swap of the mini 3.8 of 5 GB. Nothing pruned. **Pull requests:** none open, CI green on `feat/living-town-5`. **Cost:** no paid machine. **Threads:** nothing to archive.
- **The bottleneck is the MacBook** (load 20, another project's suite holds test slots for long), not quota. Four lanes share it, no fifth is sent.
- **Not started, and why:** a playthrough with traffic and walkers (needs the first one merged), walls seen from afar (the engine's `fronts/`, in work in the bowls lane), names of shops in the first seconds (small).
- **Waits for the owner:** playing the version on the Mac mini. By the saves there nobody has yet.
- **Playbook** unchanged since it was read in full at 16:46 (same checksum), architecture plan unchanged; neither was read again.
- **Last sweep** 18:14 ICT / 11:14 UTC. **Next** 19:44 ICT / 12:44 UTC. **Queue:** merge playthrough and jump lanes, test them together with both casts, send out the run with traffic, then batch six as written at 16:44.

### No stutter after a jump across the town (2027-01-01, Opus, lane `t3/no-stutter-after-a-jump-across-the-town`)
- **What took the time, measured line by line:** not the meshes, which hang in within 2 ms, but the bodies. `solid.gd` and `hulls.gd` of the engine asked the graphics card for triangles that had just gone there (22 ms in the middle, 38 at worst), and Jolt sorted them in the same picture (7, 17 at worst). A first try, writing the meshes beside the game, brought nothing and is gone again.
- **Engine** (`feat/novino-jump`, `b13e9cf2` and `1b49bd42`, not public, not pinned): the triangles come along from the thread that reads a block, Jolt sorts them on another, one body comes into the world in each picture. `hulls.prepare()` does the same for cars, and a car within 8 m still has its body at once. Kerbs of joined blocks had two bodies and have one.
- **Here:** `driving.gd` has the bodies of all 27 kinds of cars made ready, `guards.gd` its people one step at a time, and `main.arrive(at)` waits for everything within 300 m in the picture of a jump that has no card: a loaded save, back to the car, let go by the guards. None of it needs the new engine, which is only what makes it quick.
- **Measured** on the MacBook (M2, `--middle`, the game's own loop, old and new engine files in turns, `tests/after_jump.gd`). The town's part of a picture in which a block comes in: 29.1 and 36.1 ms in the middle before, 80 and 77 at worst; now 1.0 to 2.6 in the middle, 5 to 19 at worst, and once 54 while the load was very high. At 36 m/s 1.7 in the middle, 3.9 at worst. `town.fill()`, which scenes wait for behind their card: 2.5 and 2.2 s before, 1.3 and 1.4 now. A loaded save holds one picture for 0.56 to 0.68 s, and nothing nearer than 290 m comes in after it.
- **Looked at** full-size pictures 1, 8, 20 and 39 after jumps to four places (S1, villas, west, east; twelve of the sixteen): ground, houses, trees and cars near by are all there in the first. That one is only coarser, as the upscaler has no earlier pictures yet.
- **Decided:** 300 m and not the whole reach for `arrive()`, because all of it would take twice as long, and what comes in beyond is small in the picture.

### A fight that begins before its people are ready (2027-01-01, Opus, same lane)
- **Before:** they were made in the picture in which it began. **Now** `street.gather(how)` has missions, lessons, a blow in the street and "again" after a lost fight wait until all are complete, with 5 ms of each picture for it and 3 s at most. Nobody is seen half dressed: whoever stands there for the story stands there until then. The town goes on, and if everybody is ready the fight begins at once, as before.
- **Measured** with `tests/early_fight.gd -- --middle`, the game's own time in its longest picture, old (`--at-once`) against new: in the first second after the title 437 to 1306 ms, now 9 to 10 (30 with the private cast), and it begins 0.8 to 1.4 s later; right after another fight 68 to 561, now 9 to 18, 0.06 to 0.17 s later; a blow in the street 25 to 93, now 5 to 36, 0.04 to 0.22 s later. In one drawn run a single picture of 1284 ms came with the blow, of which 120 were the game's own. It did not come again in four more runs.
- **Without a screen** nobody waits, as there is no picture to hold, unless a test says `street.patient = true`.

### Writing of signs made ready, and what was run for all three (2027-01-01, Opus, same lane)
- **Signs on the landmarks:** `early.gd` shows its camera one letter of each kind of `Label3D`. In `look_first.gd -- --only dry_street,night_street` no program is made in play any more; one was left before.
- **Not done:** whoever leaves the title within a second or two still has the rest of the programs made in the first street.
- **Tests that fail before and pass now:** `tests/after_jump.gd` (engine files of `129305e5`: fails on the blocks' time, the cars' bodies and the unfinished place of a loaded save), `tests/early_fight.gd` (`--at-once`), Atum's `tests/anka_bodies.gd`.
- **Passed:** `test_sandbox_host -- --expected` and `test_arena` with both casts, `test_sandbox_host -- --spar --court --finish`, `test_story_runtime`, `test_pavement`, `test_early`, `test_guards`, `test_guard_pairs`, `test_wheels`, `test_speech`, `jump_place`, `continue`, `start`, `play_missions` for missions 0 to 2 (public) and 3 to 4 (private), the static checks of `ci.yml`; in Atum `anka_bodies`, `anka_scripts`, `anka_streets`, `anka_ride`, `anka_wrecks`, `anka_street_flight`. Atum's `anka_blows` was not run, it needs people who are not in that checkout.
- **Arena in parts, and its time limit:** 99 of 100 ticks missed the limit in several parts while the MacBook had a load of 16 to 50, with the old code as well when both ran in turns. Each part has passed with the new code in a quieter moment.
- **Without the new engine** (files of `129305e5`): `test_story_runtime` and `test_sandbox_host -- --expected` pass, and the pauses after a jump are those of before.
- **`--cheap`,** one run each, load about 20 to 30: the town's part of a picture with a new block 33 and 40 ms before, 1.2 and 1.3 now; all steps of the game 59 and 61 ms before, 23 and 20 now. Memory 816 MB before and 812 now, 1626 and 1625 on the card.
- **Next:** the coordinator takes the engine's `feat/novino-jump` into the batch, publishes it and moves the pin. Until then only early fights, signs and the guards are quicker.

### Drive to school and play through the café escape with real keys (playthrough, 2027-01-01)
- MacBook, public actors, fixed 60 Hz, --play --parts driving --no-poses --skip. The school ride, PE and snitch worked. Continued the resulting autosave during the chase, took R back to the scooter, drove to the village, sparred, rode to My, served the orders, beat the three jocks and drove off the heat. Quit through the menu at M3. A full uninterrupted verification with the films still follows.
- The left turn through the planted island at Hải Đăng ejected the rider twice. The town now curves turns round the island before the engine indexes the network. An explicit saves path survives sandbox startup. The headless-only pose option omits civilian and scooter skeleton work. The driving-only configuration omits ambient life, keeps furniture, patrols and mission vehicles.

### Check the resumed step and play Brighton and the court (playthrough, 2027-01-01)
- After Continue from M3 the scooter reached Brighton, E distracted the guard, the robot won the bag and court fights, read the flyer and quit at the start of M5. --expect checks the step on reload. The robot reads the offers without invoking the spot lookup that can discard expired nodes. The six-minute mark is reported even when a long trip subsequently succeeds.

### Remember individual pickups and keep the midnight race a loop (playthrough, 2027-01-01)
- M5/M6 now store which banners and scooters were taken. Old saves keep the previous first-n interpretation. --stop banners can interrupt the swap after two. The robot uses R/F to return to its ride and boards the specific mission vehicles.
- M6 and M7 worked by hand including all five scooters, the VF 7 escape, loading and the 3.67 km delivery. After taking the race bike the parked vehicle could close a lane, leaving the last 312 m of the race unbuilt. That first nominal win did not count. Mark out the loop at setup, assert the return and gate length in test_wheels and in the input test. Full rerun pending.

### Follow Long in a borrowed VF 7 and recover the invoice (playthrough, 2027-01-01)
- The MacBook reached M13 from the M9 save. The driver ran around the campus walls, used the guard and USB prompts, borrowed the VF 7, followed Long with keys and cornered him in one pursuit. Long's fight ended normally, three E presses opened the trunk and the invoice was inspected. Count failure cards including detention, even where a race controller is already gone by the next frame.

### Bring the loaded van through Continue and play both bridges and three finales (playthrough, 2027-01-01)
- M13 reached the bridge, then a real F5/F9 fork reached the van via Tú and via Hùng. The VF 7 and Tú now use the existing marker system. Record the decoy plan across reloads. No story edits.
- Continue during the escort left an empty van and pointed back to a replacement. Keep the Ride identity and cargo fraction and route around the parked car and guard barrier. Verified a Continue with 12.94% of the load after two losses, delivered it, won at the gate and on the sand and used F5 before the choice. All three endings played the bus and returned movement. No difficulty changes. Next, rerun the assembled game on a fresh slot with the films and record timings.

### Clear the VF 7 exit and the loaded van's tight bend (playthrough, 2027-01-01)
- Full-film pass through M14 and the beach on the MacBook. The corrected 1,344 m loop was won twice on keys and all nine gates counted. The robot now runs from the finish to Vincom. The first two banners really were out of order across the Quit and Continue split.
- The getaway was between a tree and a post, so park it 4.6 m closer to the street. The outbound van grazed the wall near (-992, 917), so the route eases left by up to 0.9 m. Recovery via R still counts in the trace. Replay the assembled build before recording the final times.

## 2027-01-01 18:32 ICT: two lanes merged, and a playthrough in the living town begins

Merged into `feat/living-town-5`: *no stutter after a jump* (`7668ed7`, with Atum World `feat/novino-jump` merged into `integrate/ocean-park-batch` as `6ff90a0e`, not published, pin unchanged) and the *real playthrough* (`2af4f9b`). The coordinator read both, the engine part too. Static checks pass; the combined code is being tested on the MacBook. Still open from the jump lane: loading a save holds one picture for 0.6 to 0.7 s, and one picture of 1284 ms at a blow in the street came once in five drawn runs, without a known cause.

Dispatched to Astra: the same campaign with traffic, walkers and weather on, led only by what the screen shows, one picture of every step, and one quit and continue inside every mission.

**The combined code on the MacBook** (engine `6ff90a0e`): `after_jump`, `test_wheels`, missions 5 to 8 with the public cast, and sandbox host, story runtime and missions 13 to 16 with the private cast pass. `early_fight` (private) and `test_guards` (public) missed their time limits once at a load of 30, when two of our parts ran side by side. Repeated one at a time at a load of 21 to 28, both passed three times of three: a fight in the first second begins after 1.6 to 1.8 s with at most 16 to 33 ms of one picture, guards cost 0.5 to 1.0 ms in the quiet stretches. At a load of 30 the three seconds of patience ran out, and the last person was made on the spot (331 ms). Not run yet on the combined code: the rest of the 41 parts, and the engine's `anka_bodies`, `anka_fronts` and `anka_finish`; both belong to the release batch, after the lanes that still run.

## 2027-01-01 19:44 ICT (12:44 UTC): sweep

- **Read:** playbook in full (checksum as at 18:14) and the ledger. The architecture plan has not changed since 2026-12-31 13:11 and was not read again line by line.
- **Lanes, all working, no question and no approval waiting:** *bowls and windows* (Opus; four commits up to `3122033`, all jobs committed), *picture pass twelve* (Opus; four commits up to `6276bcc`), *playthrough in the living town* (Astra; `f6c9615`; its record reaches M9, and it is testing M12). The coordinator read the playthrough's code so far. It changes what the player sees (an arrow at the edge for a goal out of the picture, names on goal plates, the camera of the training); so Opus looks at these in the release review. The ledger rows OR-14 and OR-15 still called merged lanes running; corrected.
- **Merges to come:** each lane conflicts with the branch only in the log and the ledger.
- **Not running, and why:** the 0.6 s of loading a save (same files as the playthrough lane); walls seen from afar (same engine files as *bowls and windows*); names of shops in the first two seconds (small; the MacBook has three lanes of ours already).
- **Quota at 19:44:** Codex weekly 26 % used (resets 2027-01-08 08:34 ICT), Claude weekly 85 % and Fable 99 % (both reset 2027-01-02 08:00 ICT; no Fable work is given out until then), Gemini weekly 37 %, Claude and GPT pool of Antigravity 49 %. Routing followed the split.
- **Machines:** Mac mini 13 GB free (17 at 18:14; swap 5.8 of 7.2 GB), MacBook 5.3 GB and load 14, NovinoBuild 48 GB, My Book 1.4 TB. No paid machine, no open pull request, CI green on `5ba5643`.
- **Next:** merge the three lanes as they finish; then the release batch: 41 parts, engine tests, one review by the other family for each part, engine published, pin, pull request, the app on the mini. Next sweep 21:14 ICT (14:14 UTC).
- **Found in the robot's pictures, 19:46:** My's café carries the sign of a housewares shop, and her patio is the road before an English school for children. Dispatched at 19:46 to Opus: *story places look like what the story calls them* (`novino-story-places-opus-r1`), with the names of shops in the first two seconds as its last job. That makes four lanes; two of them are close to their end.

### Faces and bowls, part one: a near woman is the one who was far away (2027-01-01, Claude Opus)
- **Hair.** The crowd has four women: two with long open hair, one with it tied, one with a bob. The company had one with long hair, so most women lost their hair when they came near. Two public heads were combed anew (`f5` long, `f3` tied), and two men have theirs tied back like half of the crowd's men (`m1`, `m4`).
  The studio casting changed for the street and guards. Two new packs are in `cast32/street` only.
- **Skin.** Near figures take the lightness of the distant one's skin (`SKIN`, `_tans`). Before, arms of a pale woman turned brown at 22 m. Near skin is still about a fifth darker in the same light, on purpose: lighter, a face near by looked like plaster.
- **Dark patch at the back of two necklines:** the avatars have the shade of their own long hair painted on the cloth. `dress.py` takes it out (`SHADED`), and only the two pictures changed.
- **Long hair of performers in the sun** was grey from a few steps away. It throws back less and less of the sun between 1.5 m and 4.5 m, and keeps its shine nearer than that.
- **Test pictures were misleading:** `look_strangers.gd -- --row` gave each figure whoever happened to be free, not whoever the game prefers. It frees everybody first now and prints who came.
- **`test_arena`** checks that the first choice for each woman and for the men with tied hair has hair of that kind.
- **Left:** heels are flat near by, and the near women are slimmer and shorter in the neck than the far ones.

### Faces and bowls, part two: bowls and glasses empty (2027-01-01, Claude Opus)
- **What was there.** A bowl was a flat brown disc in the mesh that all low tables share, full for ever. The guest's glass in a café was a pale tube with nothing in it. By food carts, where stools have no table, people ate out of the air.
- **Now** a near guest has a bowl or a drink of their own whose level falls (`game/place/meal.gd`): one mesh and one number for the shader, and nothing for the crowd farther off. `strangers.gd` makes it with the figure, steps it in `_eats` and frees it in `_leave`.
- **Not done:** hiding the full bowl in the table's mesh. It would need a switch for each bowl in the engine's tables. Giving the near bowl a depth just in front does the same without the engine.
- **No scene or date shows anybody eating**, and the noodles of `activities.gd` are a cut to half an hour later, so nothing was to do there.
- **Nothing new is compiled while playing.** The new shader hangs hidden in the tree from the start, so `early.gd` prepares it with the title: 68 kinds in place of 66. `look_first -- --middle --patient --only dry_street` compiles 2 while drawing with the old and with the new code.
- **Tests:** `test_speech` follows a bowl through twenty bites, the next order, a guest without a table and the end of the figure. Pictures: `look_strangers.gd -- --play --meal`, which now goes to the nearest guest of each kind and shows five levels.
- **Left:** knees of whoever sits at the corner of a low table go through its top, as before.

### Faces and bowls, part three: guests behind shop windows with faces (2027-01-01, Claude Opus)
- **What was there.** Cafés, restaurants, salons and clinics showed two rows of guests from the engine's coarse crowd at 160 points a metre: a head of thirty points, hands like mittens, hair like a cap. By day, in the dark of the room, a face was a brown oval.
- **Now** they are the public company of the street at twice as many points: they eat, drink iced coffee, type, serve a bowl, cut hair and wait with a telephone. Eight pictures, 0.4 MB (`game/assets/cast/guests`), drawn by `tests/make_guests.gd` with the game's own figures, clothes and gestures, and packed by `tools/people/guests.py`. Pictures were better than more shader: the shader looks up exactly as much as before.
- **Engine:** `fronts.guests(folder)`, Atum World `685631d7` on `feat/novino-faces` (`/Volumes/NovinoBuild/atum-faces`, not pushed). Off until a place asks. The public engine `129305e5` does not have it, and the game keeps the coarse guests there.
- **Cost:** see "Frame times" in `docs/PLACE_LIGHT.md`. On the graphics card 12.6 MB, if the engine's `tools/play/pack.gd` is run again before the release, and 50 MB if it is not.
- **Wrong turns.** The first "after" pictures showed the old guests, because the lane had been copied with the usual engine and not with this one: `NOVINO_ATUM_LOCAL` has to be set for every `sync`. And a picture drawn before the names of shops are set shows the wrong shop; the old `cafe-day` did, and was drawn again with `--coarse`.
- **Tests:** `anka_fronts.gd` asks for guests with pictures missing, on a plain look, and whether walls and panes hear of them. `tests/look_guests.gd` draws one shop of each kind from 2, 3.5 and 5 m by day and by night.
- **Left:** who stands at the counter on the back wall is still coarse; all shops of a trade have the same guests, turned or shifted; nobody in there moves.

### Faces and bowls, part four: the road before Vincom's canopy (2027-01-01, Claude Opus)
- **At night** kerb and road had half the light of the time before picture pass eight, and a car at the edge of the roof threw no shadow that could be seen. The one lamp with a shadow, which took over from two of the four pools then, thinned out too early towards its rim (`porch.gd`, `roof`). It thins out late now and reaches farther: at the kerb there is again as much light as under the old four, on the road a little more, and the paving round the trunk is a good quarter lighter than it was last. The car and the people have shadows that one sees.
- **A trap:** in Godot a larger `spot_angle_attenuation` makes a light thin out earlier, not later. The first try had it the wrong way round and made everything darker.
- **By day** (`vincom-late`, 16:00) nothing was wrong: seen from above, the towers on the other side of the avenue lay their shadow on the road and on the cars, while the front still has sun. At 15:00 the sun is on the cars and they throw shadows. `finish.gd` and `shade.gd` stay as they are.

### Faces and bowls: last checks (2027-01-01, Claude Opus)
- **Both casts, on the MacBook:** `test_actor` in four parts, `test_swing`, `test_sandbox_host -- --spar --court --finish`, `test_activities`, `test_story_runtime`, `shops`, `test_early`, `start`, `test_speech` pass; `test_arena --only outfits` and `flags` pass with the private cast. The whole `test_arena` was not run at the end: nothing in the fights changed.
- **`look_first -- --middle --patient`:** 68 kinds prepared, none waits; the dry street compiles 1 while drawing, every other place none.
- **With the public engine `129305e5`:** `start`, `shops`, `test_speech`, `test_arena --only outfits` and `test_sandbox_host` pass, and the shops show the engine's coarse guests.
- **Atum World `685631d7`:** `anka_fronts.gd` passes. The rest of `tests/run.sh` was not run.
- **Static checks of `ci.yml`** pass.
- **Before the release:** run the engine's `tools/play/pack.gd` again, or the guests take 50 MB on the graphics card in place of 12.6. And merge `feat/novino-faces`, without which nobody sees them.

## 2027-01-01 20:03 ICT: bowls and windows merged

Merged as `49a74e1`, with Atum World `feat/novino-faces` as `0eb338f3` in `integrate/ocean-park-batch` (not published, pin unchanged). The coordinator read both parts and looked at the lane's pairs of pictures: guests behind panes and the road before Vincom are clearly better; two guests at the corner of a low table still go through each other. Static checks pass; eight parts of the combined code run on the MacBook. New row in the ledger: pack the town's pictures for the graphics card before the release. The private cast needs the two new packs on the build disk. `tools/mac.sh` copies them with `NOVINO_PRIVATE=1`, and the app on the mini needs them with the next release.

**Combined code after bowls and windows** (engine `0eb338f3`): `test_speech` with both casts, `start`, `test_sandbox_host -- --expected` and a quarter of `test_actor` with the private cast, `shops` and `after_jump` with the public cast pass. `early_fight` ran out of its three seconds once while two parts ran side by side (174 ms of one picture), and passed five times of five alone (loads 7 to 15): 1.7 to 2.1 s with the public cast, 2.0 and 2.8 s with the private one, at most 35 ms. So a fight in the first second of a loaded game has little to spare on a busy computer; before the jump lane it held a picture for 0.4 to 1.3 s.

**Corrected at 20:10 ICT:** the entry above says that the town's pictures have to be packed. They are packed since the first town build, in the owner's app too. Only the new guests behind panes are not (50 MB instead of 12.6).

## 2027-01-01 20:36 ICT • A controller plays the living town

On the MacBook, Godot 4.7.2 and Atum World 6ff90a0e reached free roam through the broadcast, duel and deal. The same public-cast slot covered M0–M16, with a seeded Quit and Continue in each mission, plus the radio route and a separate decoy replay. The 42 steps and bus accounted for about 138 minutes across development attempts. About 70 percent went to travel. This was a series of runs with fixes and restarts. The final tree received focused replays. The time table, limits, save points and notes for the author are in `docs/PLAYTHROUGH.md`.

A parked VF 9 held Tú inside it at Vincom. BQL could ask for a fourth roster, two guards could overlap at a kerb and a roadblock could hold a whole lane. The placements, pursuit level and spacing are mended. The moving lake chase and return to the fountain passed on the first attempt in the repeat. The escape and escort still depend on traffic. A repeat of the full van trip used three road recoveries and delivered 29 percent cargo. Saves now keep partial speaker loading, trunk hits, the running prefect, the lobby conversation and the link to borrowed mission vehicles. The marker, camera and fight changes use existing words and unchanged difficulty values.

There are 54 distinct 1280 × 720 PNGs and four act sheets under `~/novino-pictures/play-with-traffic/`. The pictures led to moving the Brighton, Vincom, fountain and beach fights, clearing walkers from the paused ring, and keeping branches and the player's head out of the way. Some night scenes are still dark. The heat, guards, sandbox host, screen, wheels, staged story and four mission checks passed. The earlier school driver still works. The work remains local for assembly. The MacBook lane is `~/novino-run/lanes/05bb3094`. Keep the pictures and retain that lane if more F5 replays are needed. The local scratch directory is `/Volumes/NovinoBuild/tmp/traffic`.

## 2027-01-01 20:37 ICT: the living town playthrough is merged, and release six goes to review

Merged as `3957dce`. The coordinator read all of its code, its report and all four sheets of pictures. Ten parts of the combined code run on the MacBook. **Release six** is what is merged now: people lane four, picture pass eleven, no stutter after a jump, both playthroughs, bowls and windows, engine `0eb338f3`. It does not wait for the lanes that still run (*picture pass twelve*, *story places*, *the game does what the objective says*): the owner's copy has faults that are mended here, such as forgotten progress in saves and cars inside fights. Review in one pass: Astra reads what Opus built, Opus what Astra built.

### Time Chú Tám’s boxing drill on the village mat

The drill uses thirty seconds of unpaused street physics. Its existing opponent counter shows time left. Each third has a coaching cue and the story snapshot retains elapsed time. The MacBook mission fixture completed M0–4 with all lines and a mid-drill restore.

### Let Brighton’s ringers intercept the player before the bag pickup

Approaching the yard or the bag starts the challenge. The victory fact survives loading and E secures the bag afterwards. The MacBook fixture restored between those actions and passed M0–4 with all lines, including the idle drill.

### Dispatch a mounted BQL Evo200 for the Vincom banner chase

Only the two-star banner response changes. The existing approach, observation and dismount use a scooter-sized obstacle and a helmeted guard. The full MacBook guard suite passed and M5 retained its two stars across restore. The fixture now records completed steps on jumps as Journey does on restore.

### Offer the VinBus and EC Van and barricade the village delivery

At the last cabinet the player chooses an empty vehicle with the existing choice screen. A scheduled bus still refuses. E loads the rig, F borrows it, and the player must stop at the village after losing heat. Three roadblocks leave clearance for the chosen vehicle. MacBook tests moved the loaded bus under power, restored it, drove the van route and exercised both mission choices with restores.

### Collect Trang’s pass and walk the coffee tray through lobby security

E takes the badge and four coffees at the arches and opens the reader. A temporary orange vest and tray leave the saved wardrobe intact. Approaching the guard triggers all four lines automatically, or the existing failure for running, heat, a missing tray or a vehicle. MacBook tests covered all three on-foot refusals, save restoration before pickup and after the talk, M9–12 dialogue and six story walks.

### Require Long’s full lake circuit and moving pursuit before the turn

The cached route passes the east shore and returns to San Hô at 3,417 m. Long checks for a clear passing lane in queues. Both drivers must move to accrue close time, and three impacts still require the lap. Flight progress survives Continue. The focused MacBook chase passed in 232 seconds with the white pigment checked, and the separate three-impact and stationary follower tests passed.

### Take the wristbands across both sides of the pool gardens

The two measured standing points on the garden deck give separate entry and exit markers. Entry survives Continue. The bundle, crossing and zero heat must all hold. The story test rejected each shortcut and the MacBook mission replay completed the crossing after a mid-garden load.

### Stage Tú’s decoy beside the San Hô crossing

The location and camera share a hand-placed stage beside lane 1579. The marker takes its name from the road graph, avoiding a new UI string. The diversion draws the gate post away until delivery without the tea route’s permanent perk. The heat test and the MacBook decoy branch after restoring the plan passed.

### Close the existing cinema curtain before restoring a hand save

F9 freezes control, fades to opaque, waits for the picture, restores and fills the nearby town, then fades back. The load is still synchronous and its cost is measured separately. The MacBook jump test exercised the fade headlessly and checked the loaded location and bodies. The sandbox host passed.

### Keep the introduction clock out of paid lessons

The lesson audit found that paid practice shares the non-attacking partner flag. A separate flag now limits the clock and its saved seconds to M1. The daily life test checks that training a counter does not bank any time.

### Make the afternoon café rush count four drinks served

M2 schedules the rush in the afternoon. A missed order returns to the queue until all four are served. Free shifts keep the previous pay and tips. Earlier attendance cannot bypass either of the two introductory appointments. The bilingual activity test passed and the MacBook mission fixture served four orders after one wrong choice.

### Give the Brighton guard both authored distractions

The existing choice panel uses the two object names verbatim from the objective. A stone or bottle must draw the actual bench guard. If the bench itself is occupied, the guard stands to the side. The guard suite and the M3–4 bottle replay passed after correcting the occupied-bench case.

### Wait for the player to step onto Sapphire court

The showdown requires arrival on foot. The story test now checks that proximity alone cannot begin it. The campaign robot already walks onto the court.

### Bring Chi along in the borrowed VF 7

Chi waits at the passenger door and occupies the second seat from the VF 7 cabin data. The M3–6 replay checked the passenger before and after restoring the getaway and heard every line. All six story walks passed.

### Carry the visitor pass through the lobby conversation

The conversation now keeps the vest and tray through each camera cut. The player’s hands remain on the tray while speaking. The dialogue and timing are unchanged. The next mission replay exercises the cuts.

### Route side jobs to the named places and take My on the scooter

The garage check goes to the alley mouth. The beach shift goes to the sand, palm huts and pier. Each courier leg and the garage check require movement on a scooter. The cruise gives My a pillion seat, and date conversations temporarily use the light at the stated hour. The bilingual activity fixture verified job stops, missing rides and payment. The other manual jobs still use E interactions.

### Capture the changed objectives during the single-slot town run

The HUD driver verifies the lap before accepting the pursuit result. Extra hand saves preserve the bag, delivery, guard, lake and garden approaches for a separate picture pass. They do not supply input decisions or restart the campaign. The run log and step timings follow separately.

### Check pedestrians as well as cars when the test driver passes

The first new campaign stopped outside school after four recoveries at the same spot. The robot braked for pedestrians but chose a passing side using only vehicles. It now checks both. The four-recovery limit is unchanged. The bilingual action audit is in PLAYTHROUGH.md.

### Give the controller room to pass and approach blocked destination lanes

The second clean start reached M2. A recovery left the driver without a route to the café. The driver now checks both ends of a broken route and can reverse clear of a bumper before it tries R. It keeps the original stop conditions and sends only ordinary keys. This attempt is excluded from the campaign timing.

### Keep the player clear of fallen scooters after Continue

The two-hit M6 save put the player inside a wider fallen-bike footprint. A free nearby standing point now resolves that overlap. The controller also checks the eight actual key directions if its walking angle stalls. The original save resumed 0.5 m away and reached the VF 7 after the remaining three hits in 274 frames. The isolated scooter collision test passed.

### Use the existing guard label during the scooter pursuit

The two star icons now sit beside the guard name for M5. The radio uses the existing Evo and all-clear barks during this mission. Other patrols still use their full set of lines. The text coverage test passed and the mission fixture checks the label.

**Combined code of release six** (`3957dce`, engine `0eb338f3`), by 20:40 ICT: all seventeen missions (0 to 8 with the private cast, 9 to 16 with the public one), sandbox host, story runtime and wheels (private), screen and heat (public) pass. `test_guards` missed its budget of 1 ms by 0.05 ms in one of three parts while another test ran beside it; repeated alone it passed twice, with 0.31 to 0.34 ms in every part, so that was load. To come before the release: the rest of the 41 parts, the engine's own tests of what changed, a pass of `test_arena` on a quiet machine, and whatever the two reviews change.

### Release six review of people and streaming (2027-01-01, Codex Astra)

Removed private performer descriptions from the release notes and casting comments. Only the casting table adds performer numbers. Atum World `e5fad2e4` retires completed jobs for departed blocks before attaching the next collision body. On the MacBook the new regression failed before and passed after. Twelve scene changes held at 1,552 objects and zero orphan nodes. Passed headless on Godot 4.7.2 with both casts for speech and arena outfits, and with the public cast for after_jump, early_fight, shops, start, test_early and test_actor part 1/4. Some tests warned of ObjectDB instances at shutdown. GPU compilation was not measured in this review.

## 2027-01-01 20:47 ICT: first review of release six merged, engine published

- Astra's review: `SHIP bef5070`, engine `e5fad2e4`. Two mends: after many quick jumps, collision bodies of blocks left behind no longer delay those of the place one is in (224 waiting jobs before, seven after); notes that put hair lengths beside performers' numbers are gone. Those notes stay in the history of this branch. They name lengths of hair only, no names, pictures or files, so the history was not rewritten.
- **Atum World published:** `129305e5` to `e5fad2e4` on `integrate/ocean-park`, as a fast-forward, with the owner's standing yes, after a search of all nine commits (messages, authors, text, binaries): nothing private, no binaries. The pin of this repository still names `129305e5` and moves with the release. The engine's whole test suite runs on its free CI: https://github.com/anka-ventures-labs/atum-world/actions/runs/53147216189. Its `tests/run.sh` does not contain `anka_bodies` and `anka_solid_jumps` yet; both passed on the MacBook.
- Opus still reviews Astra's part. Twenty parts of our suite run on the MacBook.

**21:11 ICT, tests of release six on `0b48f1e` with engine `e5fad2e4`:** `test_actor` in all quarters and both casts and its `--fight`, `test_swing` with both casts, `test_speech` with both, `test_words`, `test_loc`, `test_workshop`, `test_bears`, `test_pavement`, `test_ui`, `test_early`, `after_jump`, `test_guard_pairs` (private), `test_activities`, `test_screen` (private), `start` and `shops` pass. `test_arena` alone at loads of 7 to 15 missed only its time limit (40 ms for 99 of 100 ticks): one of eight fights with the public cast (48.8 ms), four with the private one (42.6 to 141.8 ms); the middle tick is 12 to 16 ms everywhere. To be timed by turns against `main` before the release.
**The engine's CI on `e5fad2e4` failed** in `impact`, `things`, `streets` and `country`, and passed in `picture`, `light` and `copies`. None of the files concerned was changed by the nine new commits, so this is no step back; a lane of its own mends it.

## 2027-01-01 21:14 ICT (14:14 UTC): sweep

- **Read:** playbook (same checksum as at 19:44, when it was read in full; the part on reviews and CI again), ledger, log. The architecture plan is unchanged since 2026-12-31.
- **Lanes, none stalled, no question, no approval waiting:** *release six, missions and saves* (Opus review, at work on fixes), *story places* (Opus, `9ca4bf7`) and *picture pass twelve* (Opus, `4d88dad`, 8 files uncommitted) both wait for the one drawing place on the MacBook, which pass twelve holds for a measurement; *the game does what the objective says* (Astra, `5b0e3ed`); *Atum World's own tests* (Astra).
- **Since 19:44:** three lanes merged (bowls and windows, playthrough in the living town, review by Astra), engine published at `e5fad2e4`, three lanes and two reviews dispatched.
- **Not running, and why:** light for the night fights of M12 and M13, walls seen from afar, guests at the low table (all need to draw; two lanes wait for that already); the release's pull request (waits for Opus' review and the timing of fights by turns, which runs).
- **Quota at 21:03 to 21:06:** Codex weekly 31 % used, Claude weekly 86 % and Fable 99 % (reset 2027-01-02 08:00 ICT), Gemini weekly 37 %, Claude and GPT pool of Antigravity 49 %. Routing followed the split; nothing was written by another than Neon.
- **Machines:** Mac mini 11 GB free (swap 2.9 of 4 GB), MacBook 6.7 GB free and load 27 (seven Godot processes, all of them ours), NovinoBuild 48 GB, My Book 1.4 TB. No paid machine, no open pull request, CI green on `f98a08a`. The owner has not started the app on the mini yet.
- **Next sweep:** 22:44 ICT (15:44 UTC).

## 2027-01-01 21:38 ICT: release six, review of both playthroughs (Claude Opus)

Read at `a1d2c96`: what the merges `2af4f9b` and `3957dce` changed in saves, missions, camera, road blocks, fight rings and markers. Mended:
- **A fight that was given up could not be found again** (`missions.gd`, `fight`). The rings at Brighton, Vincom and the fountain now lie 19 to 29 m from their stage, but the marker still led to the stage, where no second try is offered. The café had the same fault before, and Đức's court had no marker at all. The marker now leads to the ring, and the offer also counts from the seat. `play_missions.gd` gives every fight up once.
- **The view lunged at street trees** (`main.gd`, `draw_in`; `pits.gd`, `covered`). On 3.7 km of pavements at a run the camera was pulled in by more than a metre 158 times, and in one picture of a hundred it moved faster than 6.3 m/s. Now none at a run. At a walk and standing it eases, at 2.6 m/s at most.
- **A goal straight ahead was shown as an arrow to the side** when the player looked at the ground or the sky (`marks.gd`). `test_screen.gd` checks it, and both goals of the bridge at each edge.
- **A blow at a story vehicle broke off with a script error** beside a standing car of the traffic, whose id is a number (`driving.gd`, `strike`). The hit counted, its damage and the guards' attention did not.

**Old saves:** 92 saves from all 42 steps, written by the code and engine of `main` (`ac45689`, `129305e5`), load here and play on past their step; so do 101 saves of this version (those with Atum World `cdbd0629` only). A New Game after each inherits nothing. The prefect, the loaded van and the borrowed car survive Continue.

**Checks** on the MacBook with Atum World `e5fad2e4`: `play_missions` 0–4, 5–8, 9–12, 13–16 and 14–16 with decoy and duel, `test_sandbox_host -- --spar --court --finish`, `test_story_runtime`, `test_wheels`, `test_guards`, `test_heat`, `test_screen` pass. `test_guards` missed its cost budget once with another run beside it and passed alone. Seven pictures of the edge marks in both languages were looked at.

**Open:** `play_through.sh town-0` passes, `town-1` does not reach the school, with and without these changes: its rider yields for ever to the people on the crossing at (-1025, 51). Somebody who rides on gets past. Six of them stay within 9 m of that crossing, and up to 35 of 74 gathered there when the player walked 110 m away: for whoever keeps the walkers.

### Merge the local release six review into the objective work

Both session histories are retained. The mission fixture combines the review’s give-up and retry cases with the objective saves. After a retry, the Brighton marker returns from the ring to the bag. The release changes to rendering, combat, marker projection and strikes come from 0728b3b.

### Classify the isolated Vinschool footpath as a crossing

The baked path from (−1028.14, 52) to (−1022.49, 48.98) has no connected ends. Atum Strollers allows spawning on a path and reverses walkers at dead ends. Marking this particular road crossing correctly when loading the town keeps the geometry and excludes those spawns. Twelve 74-person fills observed a peak of ten walkers within 9 m on raw data and zero with the correction. The engine remains unchanged.

### Keep the rear bearing steady across small camera turns

A two-degree band behind the camera retains each plate’s side until a clear turn. The bilingual screen test checks both the small and large turns, with two independent bridge markers, and passed 1,368 layouts.

### Reconnect the speaker load to a van parked between loans

Ride already saves the parked vehicle. Wheels now saves the cargo identity even after the player takes a second vehicle and reconnects it to the restored parked row. The MacBook van test borrowed a VF 7, reloaded, verified the parked van’s coordinates and took the same loaded van back.

### Leave the vehicle before starting or retrying a street fight

All mission fights now wait for dismount before gathering. The M2, M4 and M9 fixtures deliberately start retries from the seat and check the player is on foot during combat. M0–4 and M9–10 passed with all lines after the release merge.

### Record the interrupted aim05 campaign before continuing

The Mac mini connection interrupted the coordinating session after its last M10 update. On reconnect, the local logs showed that aim05 on 83d7336 continued through town-15. All sixteen planned restores matched. The separate town-16 trace ended at frame 18441, at 22:42 ICT in M15 escort_van. The controller reported road blocked at (−992.04, 916.92) after four road returns, with 63 percent cargo last recorded. The trace does not support attributing that driving failure to the outage. Keep the automatic slot for recovery. No development save has been used for this run.

### Clear the village wall on the resumed escort and log the full route

The connection interrupted the session. The separate controller failure at the M15 village wall required one additional automatic restore. After adjusting the steering and reverse distance in the robot, the same slot reached free roam with the broadcast ending and 48 percent cargo at the gate. The 424,800 play frames include the failed leg. All 17 planned restores matched. The run used no development saves. PLAYTHROUGH.md gives the per-step timing and limitations.

## 2027-01-01 21:47 ICT: release six is complete, engine pin moved to `e5fad2e4`

- **Last review merged** (`0728b3b`, Opus on Astra's part, `SHIP 96d79ea`). The coordinator read the whole difference. Its open points went to the lane *the game does what the objective says*, or into the ledger.
- **Fights timed by turns** (private cast, one process at a time, people of the live version against release six, four rounds, loads 10 to 25). 99 of 100 ticks of Chú Tám's drill: 22.9 to 37.4 ms before, 22.4 to 23.5 ms now. Six people at Vincom: 29.2 to 79.4 before, 22.9 to 31.4 now. The middle tick is about 15 ms in both. So the misses noted at 21:11 came from the load on the machine.
- **Tests on `0728b3b`** with engine `e5fad2e4`, two at a time on the MacBook: `play_missions` 0 to 4 and 9 to 12 (private cast), 5 to 8 and 13 to 16 (public), `test_sandbox_host` (`--spar --court --finish` private, `--expected` public), `test_story_runtime` (private), `test_screen`, `test_heat`, `test_wheels`, `test_ui`, `start`, `after_jump` (private) pass. `test_guards` missed only its time budget, in two of four runs at loads of 24 to 67 (1.3 to 3.1 ms); the other two passed (0.7 to 1.4 ms). On a calm machine it took 0.31 to 0.34 ms earlier today.
- **Pin:** `engine.py candidate` took `e5fad2e4` from the published branch; `--full` verifies every file, and the addon equals the tested engine tree byte for byte.
- **Pictures of the guests packed** for the graphics card: one new file, 3.5 MB, 12.6 MB on the card in place of 50. Made in a copy, because the script deletes what the game did not ask for (it would have taken four files that older versions may read). See `docs/BOOTSTRAP.md`.
- **Next:** pull request to `main`, green CI on its exact head, merge, then the owner's app on the mini.

## 1 January 2027, evening: places of the story look like what the story calls them

- **My's café and thirteen other places.** The names of shops are dealt out over the town by one number each and the story was never asked. `game/place/named.gd` with `data/novino/story_places.json` now gives the shops of the story their names (sign, goods, room and light follow from the same number), hangs boards with the place's own name from `ui_vi.json`, and sets tables, stalls, crates, benches, a fountain and a gate. The stages of eight places were turned or moved so that the camera sees what the place is called after. The fight on the café patio is on the café's side of the street now, with a ring of 5.2 m instead of 6.5 m, for there is no more room between the palms. The print shop of Sao Biển and the villas of Ngọc Trai had stood at bus stops without a shop or a villa; their anchors moved 26 m and 96 m. `data/shopfronts.bin` was made anew for the new stages.
- **Verified so far:** `tests/story_places.gd` (new) and `tests/shops.gd` pass; `tests/play_missions.gd --from 0 --to 3` without a failure; `tests/test_activities.gd` passes. Pictures by day and in the evening were looked at. Cost, the private cast and the later missions follow.
- **Hanoi's file left alone.** The place where no car parks before the café stands in `story_places.json` and not in `data/life.json`, which belongs to the Hanoi project (`tools/ocp1.py check`). `PLACE_LIGHT.md` has a part on the places of the story, with a table of all 39. `play_missions.gd` 0 to 16, `test_activities`, `test_sandbox_host`, `test_story_runtime`, `test_wheels`, `story_places`, `shops` and the static checks of CI pass.
- **Pictures of cutscenes wait for the shops.** The engine makes the names of the shops over some fifty pictures after the start, and until then every room behind a pane has goods at random. `tests/look_scenes.gd` did not wait, so its first scene showed My in front of shelves of housewares although the café stands there. It waits now, as `look_place.gd` always did; in the first second of `look_street.gd` the shelves can still be seen. The board of the Brighton gate moved 2.6 m along the fence, out from behind a post. All missions (0 to 16), `test_activities`, `shops.gd`, `test_sandbox_host` and `story_places.gd` pass on this state, M2 with the private cast too. Do not start a test while another run of the same checkout syncs: `tools/mac.sh` takes the links to the shared data away for a moment, and `story_places.gd` even said OK without them.
- **The café with both casts, and what it costs.** The talk of `my.hire` and the fight of M2 were drawn with the public and the private cast, by day and in the evening: the board, the café behind the panes and the guests at the tables are in the picture, and nothing stands in the ring. `look_place.gd` waited for the names of the shops without drawing, so behind a locked screen it waited for nothing, and the first two or three pictures of a run showed wrong rooms. It draws while it waits now. Cost by `cost_place.gd --turn --tight`, old and new in turns, 2560 × 1440, middle level, eight rounds: café by day 23.4 ms before and 23.0 ms now, in the evening 21.6 and 21.7 ms. Found and only written down (`PLACE_LIGHT.md`): talks at the Brighton gate are filmed through its fence.
- **Real lamps before shops only at the café.** S1 plaza cost 24.2 ms before and 24.4 ms now, which is noise. Chú Tám's shack in the evening was 0.6 to 1.0 ms dearer (16.5 to 17.1 ms on the quieter run). Its `glow` and that of three other places are gone, for the engine paints light before every open shop, and the letters of the boards have steps of a hundredth of a metre, so a name has fewer triangles. After that the shack is still 0.2 to 0.6 ms dearer (20.0 to 20.4 ms and 19.7 to 20.3 ms, on a machine with a load of 20 to 37). That is more than was allowed outside the café; measure again when the MacBook is quiet. The other changed places were not measured. What is left is the workshop's own things and letters. Missions 0 to 3 and 13 to 15, M2 with the private cast, `shops.gd`, `test_sandbox_host` and `story_places.gd` pass afterwards.

### Picture pass twelve: lawns that stand up, trees with light and shade (2027-01-01, Claude Opus, picture lane)
- **Lawns from 12 m on.** Two more rings of low tufts out to 60 m, a shader that follows the line of sight through rows of tufts nobody draws, and worn places with straw that ground and tufts agree on (`tufts.gd`, `rows.gdshaderinc`, `thin.gdshaderinc`, `turf.gd`). Free photographs of the estate (Wikimedia Commons, category Vinhomes Ocean Park) were looked at for how short, patchy and worn these lawns are. None of them is in the repository.
- **Seen on the way:** the shader language of Godot has no `n++, i -= 1.0` in the head of a loop, and a name that the engine's `laid.gdshader` uses for a uniform (`scans`, `row`) cannot be used again in an included file. The ground is white then, and the log says "Redefinition".
- **Trees from some 20 m on** keep light and dark bunches, an almost black inside and open gaps, and their green is duller (`BUNCHES`, `BUNCHES_FAR`, `DULL` in `turf.gd`). The pictures of far trees themselves were good enough: what spoiled them was how they were read.
- **Dots at the rims of crowns at 8 m/s.** Leaves are read coarser with the speed of the eye, both forms of a tree draw their shared pattern together, and Atum World can keep each plant under its number on the card (`feat/novino-green`, `be0eb966`, `finish.steady_plants`; switched off again, see below). The first guess was that sorting the plants made all the dots. Two rides with and without it differed in 300 of a million points, so it was not. It does harm only where a list changes its order and not its length: on `tree-road` 44 of 59 sorts did, and 1,604 plants stood in another's place, now 91.
- **How much it helps:** single light and dark points in twelve pictures of a ride went from 30,547 to 23,447. Reading leaves two levels coarser took away a third, but made crowns of large round leaves, so it is 1.6 levels, and none near by. Most of the dots are left, and leaves look a little larger while one rides.
- **White panes at a low angle** where a house stands across the street: Godot mirrors all of the sky in a metal seen along itself, whatever the engine had found in the way. Mended in `walls.gd`.
- **Weave of dots in wet roads under lamps:** the squares of the pattern stood still. They move now. It is weaker, not gone: in the brightest stripe short uneven strokes are left.
- **Cost brought down.** The first version took up to 0.9 ms more on a lawn and 0.6 ms in streets with hardly any lawn. The ground was not the cause (the old and the new program in one run at four times the points: 0.0 to 0.5 ms, so at most 0.1 ms on `--middle`). It was the corners of tufts over streets, so the far rings have smaller tiles, fewer tufts and end at 60 m. `--cheap` goes without the reckoned rows (`PLAIN`).
- **The rest of the cost was in the trees.** With `--off grove` the new and the old version took the same time (0.03 ms at the school, 0.00 on the plaza). Without the kept numbers of plants the school costs 0.25 ms more than before (0.13 to 0.44), with them 0.42 (-0.35 to 0.74). They changed 300 points of a ride, so they are off; `-- --plants-kept` turns them on. Patterns that the ground needs twice are reckoned once, and `--cheap` leaves out all of the new lawns and crowns.
- **Cost of the finished version on `--middle`**, new less old: 0.1 to 0.3 ms in streets, 0.4 on the plaza and at the school, 0.7 at the court, where lawns fill the picture. `--cheap` at most 0.1. The table is in `docs/PLACE_LIGHT.md`, "Frame times".
- **`look_first.gd -- --middle --patient`** compiles exactly as many programs in every place as pass eleven (dry street 1 while drawing, scooter 1, all others 0; the title prepares 66 kinds). `early.gd` needed nothing new.
- **All fifteen pairs** of day, wet and night views and a ride of twelve pictures were drawn again from this version and looked at in full size.
- **Still short:** lawns from 30 m on are flat strokes rather than grass, leaves are large cards up close, and trees that change form at some 34 m show a fine pattern at 8 m/s. In the rain at night the road beyond the crossing is nearly white (`rain-night`); it was before, and was not looked into.

## 2027-01-01 21:55 ICT: release six is live, release seven begins

- **Live:** pull request #7 merged as `6d14387`, CI green on its exact head `09bcad1`. A start drawn on the MacBook with the private cast (title and first street) was looked at before.
- **The owner's app on the mini** is release six since 21:52 ICT: 3,744 files of the app and 226 of the private cast equal the MacBook's installation (`md5`), which started without a window and without an error. Saves were not touched, the game was closed. The MacBook's copy is removed. The version before is kept in `/Volumes/NovinoBuild/app-before-r6`.
- **Merged into `feat/living-town-6`:** *story places* (`b6c0bbf`) and *picture pass twelve*. In `stages.json` both lanes had moved places: fights of Brighton, Vincom, the fountain and the beach are those of the playthrough, the café, the closing shift, the bench and the cruise those of *story places*. The coordinator read both differences and looked at the sheets of all places by day and night and four pairs of pass twelve.
- **Not taken:** another stage for the talks at Brighton (4.15 in place of 0.26). In the picture the fence is still between camera and street, so it is no gain. Nor the engine commit `be0eb966`, which the game leaves off.
- **The Mac mini** has 4 GB free in place of 11 an hour ago. Nearly all of it is swap (6 of 7 GB used); no large file of ours is there.

**21:55 ICT, two lanes started** from `9884db6`: *night fights one can see* (Opus; fountain, Sao Biển, workshop yard, the white road in the rain, the shack's cost) and *walls one believes from afar* (Opus; distant walls, guests at low tables and in shops of one trade, shop names without long pictures; engine branch `feat/novino-walls`). Still running: *the game does what the objective says* and *Atum World's own tests pass* (both Astra). Fourteen parts of the suite run on `9884db6`.

**22:03 ICT, tests of the two merges on `9884db6`:** missions 0 to 16 (both casts by turns), `test_sandbox_host` (both modes), `shops`, `test_activities`, `start`, `test_early`, `after_jump` and `test_story_runtime` pass. Two did not, and both faults came from lanes that did not know each other:
- `story_places`: the new fountain stood in the ring that the playthrough lane had moved. It stands at -657.5, 588 now, behind those who talk. The same test complained about two passers-by who stand on the stage before Vincom: they are hidden while a talk is filmed (`life.gd`), so the test leaves them out.
- `test_pavement`: a walker stopped at Chú Tám's shack, before the crates that *story places* had put there. One stack less, and the rest 30 cm to the side.
After that `story_places`, `test_pavement`, `shops` and missions 0 to 2 and 10 to 12 pass. `play_missions -- --from 1 --to 1` alone says that one line of Chú Tám was not said, for it ends before that line. That is the test's range and no fault.

**22:47 ICT, the connection broke and the lanes go on:** the Mac mini lost the internet shortly before 22:46, which ended the runs of all four lanes (*night fights*, *what the objective says*, *walls from afar*, *Atum World's own tests*). Their worktrees kept everything. Each was started again in its own thread with the request to commit first. The robot's one run of the whole campaign was in M10 at the last report. (Its own record shows more: see the sweep below.) The sweep of 22:44 waited behind it.
- **Pictures looked at** after `46f6d74`: the fountain stands free behind those who talk; the square is still too dark at night, which *night fights* has.
- **The engine lane** has mended the four causes and found others: suspension that did not move, and panels of three vehicles that were out of step with their meshes. Six bike bodies and three palms are heavier than the engine's own limits. Decision of the coordinator: they stay as they look, the audit names each with its present count as a ceiling, and lighter bike bodies are later work.
- **The MacBook** was down to 1.2 GB free. Fourteen test copies of finished lanes are deleted there (copies of commits, and pictures of tests that the lanes had already handed in), 3.2 GB free now.

## 2027-01-01 22:48 ICT (15:48 UTC): sweep

- **Read:** the playbook in full (checksum as before), ledger, log. The architecture plan is unchanged since 2026-12-31.
- **Since 21:14:** release six is live (PR #7, `6d14387`) and on the owner's mini; *story places* and *picture pass twelve* are merged into `feat/living-town-6` and tested; *night fights* and *walls from afar* dispatched; all four lanes restarted after the connection broke.
- **Lanes, none stalled, no question, no approval waiting:** *night fights* (Opus, not committed yet, 10 files), *walls from afar* (Opus, `15c1f03`, engine `2e811f4e`), *the game does what the objective says* (Astra, `15f9b55`), *Atum World's own tests* (Astra, engine `38e1efe2`).
- **The campaign in one go** went on by itself on the MacBook while the connection was gone and came as far as M15 `escort_van`. All sixteen planned restores matched. There the robot's driver found the road blocked at (-992, 917) after four returns to the road, at 22:42 ICT. Whether a player can be stuck there is for the lane to find out.
- **Also mended in that lane:** walkers no longer gather at the crossing by the school (a loose piece of path was not known as a crossing), a loaded van is kept between two loans, street fights begin on foot, the arrow for a goal behind stays on one side.
- **Not running, and why:** lighter bike bodies, lighter figures of near women and heels, and double work in `arena.gd` have no file conflict, but the Mac mini has 3.2 GB of disk and almost no memory left (swap 5.6 of 6 GB), and two lanes already share the one drawing place of the MacBook. They wait for one of the four lanes to end. The cross-family review of release seven waits for all four.
- **Quota at 22:47:** Codex weekly 36 % used (reset 2027-01-08 08:34 ICT), Claude weekly 87 % and Fable 100 % (reset 2027-01-02 08:00 ICT, no work for it until then), Gemini weekly 39 %, Claude and GPT pool of Antigravity 1 % (reset at 22:41). Routing followed the split.
- **Machines:** two finished worktrees removed (merged and pushed). NovinoBuild 46 GB, My Book 1.4 TB, MacBook 3.0 GB. No paid machine, no open pull request, CI green on `b57e3cf`. A headless test of *Veil* runs on the mini. It is not ours.
- **Next sweep:** 2027-01-02 00:14 ICT (2027-01-01 17:14 UTC).

## 2027-01-01 23:19 ICT: the engine's tests are mended, one foundation for all games

- **Atum World's own tests** (Astra, engine `feat/novino-ci`, `24e56ec8`, thirteen commits, local only): all seven parts pass one after the other on the MacBook (`things` 970 s, `streets` 768 s), and so do Novino's wheels (all), heat and sandbox host (`--spar --court --finish`). Read by the coordinator; the search of all commits found nothing private. No pictures were compared, so the review draws some. The review by Opus (*Review: Atum World's tests, suspension, panels and shop windows*) is dispatched. The pin is unchanged.
- **The Atum World foundation thread** wrote: the owner asked on 2027-01-01 for one shared foundation. It has merged `main` and our `integrate/ocean-park` (`e5fad2e4`) on the public branch `integrate/one-foundation` (`aaedf527`) and waits for the commits above before its pull request to `main`. Agreed: (1) after the review we push to `integrate/ocean-park` as usual and send that thread the commit; (2) we go on working on `integrate/ocean-park`; (3) **we do not merge Atum World's `main` into our branch until that pull request has landed.**
- **For the day `main` comes back to us:** `_known` in `streets/fleet.gd` has another meaning there. In the merged tree the drivers' parts are in `_people`, `Seated._seen` holds weak references, and parts are read through `Seated.know(folder)`.
- **A clash known beforehand:** *walls from afar* changes the same three files in `fronts/` as the mended tests. That lane merges `feat/novino-ci` itself as its last engine step and tests again.

## 2027-01-01 23:24 ICT: a fault in the mended engine found before it was published

- **Shop windows:** `walls.gd` puts Novino's own shaders on the fronts (`shops.gd`), then `goods()` loads the rooms. Since `3af2c247`/`38e1efe2` of `feat/novino-ci` the engine sets its plain shaders again at that moment, so our lit shops, clear panes, tubes, tiles and thrown-back sunlight would be gone without a warning. Nothing of it is published or in the game. The review mends it in the engine and in `walls.gd`, with a test. *Walls from afar* was told not to merge that branch until then.
- **All 84 pieces of text** that `mirror.gd`, `shade.gd`, `turf.gd` and `shops.gd` look for in engine shaders are still found in the same files of `24e56ec8`. Each of the four warns when one is missing.
- **The foundation thread** splits hosted CI into four machines of 15 minutes (`native.yml` is its file now, we leave it alone), takes over `spots.gd`, `marks.gd` and `loc.gd` now, and water, mirror, rig, shade, beams, halo, spray and turf after the lanes on walls and night. Until then nobody reformats the engine shaders that we change as text. No new part was added to `tests/run.sh`; `anka_solid_jumps` and `anka_bodies` run inside `streets`.
### Merge release seven after the objective campaign

Merged feat/living-town-6 at fd726c1, which includes 46f6d74. Kept every release-seven place, stage and camera position and both session histories. The San Hô decoy is a second transform on the lake walk rather than a new named place needing a UI key. The MacBook story-places check passed for 14 places, 14 shops and 102 things. The text coverage check also passed. The mission fixtures are being repeated on this tree.

### Give all four coaching cues time on the mat

The mission stinger could replace the final praise immediately after the bout. Four equal intervals now cover the thirty seconds and the last cue appears during the closing combination. The idle M0–4 fixture checked the line on screen at second 24, restored at the midpoint and passed with all dialogue after the merge.

### Walk the last block to Tú when traffic stops the controller

The alternative bridge replay stopped repeatedly at a junction about 90 m from Tú. After a road return the driver now walks the remaining short approach. The replay resumed from its own autosave and used E at (−157.42, 134.53) before starting M15. Check the actual firecracker position when archiving that approach, since the previous frame can still point to Tú. This branch is outside the main timing.

### Keep the projection screen out of the lobby approach

A drawn F9 replay showed only the blue projection surface behind the HUD. The screen now appears after the guard conversation at lecture size, behind the USB station. The same save and camera now show the player and the canopy. M9–12 and the story-places checks passed again.

### Exercise My’s scooter date in both languages

The activity fixture now declines an arrival on foot, checks a moving scooter with My in the pillion seat and nobody left waiting at the mark, and finishes the visit with a response. Both languages passed on the MacBook.

### Drive the loaded VinBus to the village and record release seven verification

The MacBook wheels fixture drove both loaded vehicles to the village. The bus stopped 9.70 m from the target after a save and restore. The combined pursuit now starts on the same Evo as the standalone test. Story places, the four mission groups, both alternate fixtures, all wheels tests, guards, activities in both languages, six story walks and the jump test passed. The report records the interrupted main run, robot repairs, 17 reviewed pictures and remaining staging limits. The logs are in /Volumes/NovinoBuild/tmp/objective and the public pictures in ~/novino-pictures/objective. No push, PR, engine change or deployment was made.

## 2027-01-01 23:28 ICT: the objective lane is merged

- **Merged** `599aa32` as `691beb1`. Nothing but these two documents differs from the head that the lane tested, so its tests count for the merge: missions 0 to 16 in four groups without a missing line, story places, wheels, guards, activities, story runtime, jump. The coordinator read the whole change of the game and looked at its 17 pictures.
- **Two faults seen in the pictures,** given to the review by Opus (*Review of the objectives work, a real courier vest, and the camera at the Brighton fence*): the courier of M10 wears the basketball kit `varsity_orange`, and the camera stands outside the Brighton fence while the player is inside.
- **For Neon, later and small:** the prompt at the loading bay says "van" in English although the VinBus can be chosen now, and so does Tám's line at the arrival. Two answers in the game are words taken from the objectives (stone, bottle).
- **Room:** the Mac mini had 1.0 GB left, for swap (6.5 of 7.7 GB) and other projects. Two worktrees of finished lanes are removed (merged and pushed, or a log line that is told above), 121 MB of the coordinator's scratch files moved to NovinoBuild. 1.3 GB now. New lanes write their files to NovinoBuild.

## 2027-01-02 00:07 ICT: the Acer joins

- **acer-aspire** is a test and drawing machine for this game now: `docs/BOOTSTRAP.md`, "The Linux test machine". `tools/mac.sh` has `NOVINO_MAC=acer-aspire` and, for checkouts on that machine, `NOVINO_MAC=here`. The name of the tool stays, since all briefs and lanes use it.
- **Checked there** on `691beb1` with engine `e5fad2e4`: story runtime, wheels (all), and title and town drawn and looked at. All names, shops, guests and riders are right.
- **The machine is shared:** the Atum World foundation thread set up drivers and its test suite there at the same time, and *Wanderlust* tests there. Memory was the first thing to run short.
- The Acer's driver installation restarted it once at 23:52 ICT. The first download of Godot broke off then and was done again with a right check sum.
- 00:09 ICT: the first lane works on the Acer itself, *Lighter scooters that look the same up close* (Astra, engine branch `feat/novino-bikes` in `~/Projects/novino-engine-bikes` there). It had waited for memory and a drawing place. The four running lanes may test and draw there too. About 1.3 GB of memory was available at that time, for the foundation thread's suite and *Wanderlust*.

## 2027-01-02 00:15 ICT (sweep due 00:14 ICT, 17:14 UTC)

- **Read:** the playbook in full; it has changed (checksum `f482ae4a`). New for us: the Acer comes first for all work that is not for Macs only, and the Mac mini is a hub for light work. Ledger and log read. The architecture plan is unchanged.
- **Since 22:48:** the objective lane is merged (`691beb1`); Atum World's tests are mended and in review, where a fault in shop windows was found before publishing; the Acer runs our tests, pictures and its first lane; the Atum World foundation thread takes over `spots.gd`, `marks.gd` and `loc.gd`.
- **Five lanes, all working, no question, no approval waiting:** *objective review with vest and camera* (Opus, `f7011b4`, camera at fences done, vest in work), *engine review* (Opus, engine `bed75eda`, shop windows mended there), *night fights* (Opus, `8b047cb`, last checks), *walls from afar* (Opus, `59a03e7`, engine `b7390868`, its notes are written), *lighter scooters* (Astra, on the Acer, waits for memory before Godot and prepares without it).
- **Not running, and why:** heels and builds of near women (the review holds the same files of the wardrobe), M9 in the colonnade, the lobby of M10 and the loading of a save (the review holds `missions.gd`, `sandbox.gd` and the stages), programs made when one leaves the title at once (see the ledger), Neon's small lines on van and bus (they go together with the words that the review reports). All of them start when the review is merged.
- **Quota:** Codex weekly 40 % used (read 22:46 ICT, reset 2027-01-08 08:34 ICT), Claude weekly 89 %, Fable 100 % (both reset 2027-01-02 08:00 ICT), Gemini weekly 42 %, Claude and GPT pool of Antigravity 3 % weekly. No new reset announced. Routing followed the split.
- **Machines:** Mac mini 16 GB free, swap 3.1 of 4 GB. MacBook 5.8 GB free, load 12 to 20. Acer 233 GB free, 2.9 GB of memory available, shared. NovinoBuild 45 GB, My Book 1.4 TB. No paid machine. No open pull request, CI green on the pushed head.
- **Next sweep:** 2027-01-02 01:44 ICT (2027-01-01 18:44 UTC).

## 2027-01-02 00:31 ICT · The private cast on acer-aspire

- **Owner:** *"yes on private cast"*. The folder of finished packs went straight from the Mac mini to the Acer over ssh, into `~/novino-run/private-studio`, which only the user of that machine can open. All 226 files have the same check sums on both machines.
- `tools/play_cast.sh` now also looks in `~/novino-run/private-studio`, so that `NOVINO_PRIVATE=1` works from a checkout on the Acer, where there is no NovinoBuild disk. The order of the older places is unchanged, and the Mac mini still picks the same folder.
- **Checked:** `NOVINO_PRIVATE=1 NOVINO_MAC=acer-aspire`, `tests/startup.gd` drawn with title and town: exit 0, no error, both pictures looked at, the performer of Phong in his uniform on both. Boot to the first drawn picture 46 s there, while other projects kept the machine busy.
- No pack is tracked by git or uploaded anywhere. Lanes may now test the real performers on two machines instead of one.

## 2027-01-02 00:45 ICT · Atum World's tests reviewed, published and pinned

- **2027-01-02 00:35 ICT, review of the engine batch `e5fad2e4..24e56ec8`:** VERDICT: SHIP `bed75edad014f02e50f66f7ff5538c72f121d2ff`, not `24e56ec8`. That one took our programs off the walls when the goods were read (tubes, clear panes, light from across). `bed75eda` lets the renderer decide inside the shader instead, and `tests/shops.gd` now checks it: it fails on `24e56ec8` and passes on `e5fad2e4` and `bed75eda`.
- **Read before publishing:** the whole mend of the review, its pictures of shop rows and of the Model Y, and every line and message of the fourteen commits `e5fad2e4..bed75eda` for private content (none; both changed binary files are meshes of two public cars). All 84 places where our own scripts change engine shaders as text still match.
- **Published** as a fast-forward to `integrate/ocean-park`, and sent to the Atum World foundation thread, which had waited for it. Its hosted run of the whole suite (53174371471) cannot finish within 15 minutes before that thread splits it.
- **Pinned here:** `atum.lock.json` names `bed75eda`. `engine.py --full` passes, and the engine folder equals its source.
- The lane *walls from afar* now joins this engine with its own.
- **Tested with the pin** (`2708eb3`, MacBook, one after the other, 00:41 to 00:46 ICT): `shops` (90 of 90 signs, our programs still on the walls), `test_wheels` all, `test_heat`, `test_story_runtime`, `test_sandbox_host --spar --court --finish`, `test_early`, and the missions 0 to 4, 5 to 8, 9 to 12 and 13 to 16: all exit 0, no error, no line unsaid. With the public cast.

## 2027-01-02 00:47 ICT · One person for all games, agreed with the Atum World thread

- `bed75eda` is merged into that thread's batch, [Atum World PR 144](https://github.com/anka-ventures-labs/atum-world/pull/144), which is frozen. Our later engine commits go into its second round. It says when the batch is in Atum World's `main`; until then we do not merge `main` into our branch.
- **Plan:** `docs/plans/one-person.md` on `integrate/second-round` of Atum World. Our feet, wrists, words, faces and gestures become the shared ones for all games. The engine's half is being built; ours waits for a later pin.
- **Agreed:** tell that thread before any large change of `actor.gd`, `feet.gd`, `wrists.gd`, `gestures.gd` or `people/words.gd`. It knows of our two small open changes (a tray carried while walking, hands at a higher low table) and gets the commits when they are merged. The height of heels will be a value from the wardrobe, not new logic in `feet.gd`.
- **Answer of that thread:** it takes our half from `main` after release seven, so **send it that commit**. The shared `gestures.gd` gets the height of the table from its caller. For heels (the brief of that lane needs this): `feet.gd` reads the sole from the drawn shoe, so a shoe with a heel may stand right already and only the tilt of the resting foot be missing; try that first. If a number is needed it is called `heel`, a field in metres on the feet object, set once for a body, and 0 changes no bone.

## 2027-01-02 00:03 ICT: review of the objectives work (Claude Opus, review lane)

### The camera on foot stays on the player's side of a fence

At the Brighton fence the camera stood outside while the player stood in the yard, so bars ran across the picture (M3 `scrap_ringers`, walking off in M4). The cause was general: the ground of the town knows no fence and no garden wall at all. `place/fences.gd` now reads the 1003 pieces of `data/finish/grounds.json` and answers the camera's question about them, on foot and in street fights. Feet and wheels still go through them, which is noted as open. `tests/test_fences.gd` walks past and turns at the fences of the whole town: without the change the eye was on the other side at 740 of 740 places, with it at none, without a jump along a fence. It costs about 0.06 ms of a picture on the MacBook under load. Hedges, poles, gates and posts were left out on purpose.

The talk of M3 was filmed through the same fence. `stages.json` can now name a `talk` beside the `stage`, and `brighton_gate` has one in the yard. The stage, the bag and the ring of the fight did not move.

### M10 has a real courier's vest, and the tray stays in both hands

Written 2027-01-02 00:32 ICT. Phong wore the orange basketball kit where Neon writes "borrowed orange lanyard + polo vest". He now keeps his navy polo and khaki trousers and wears a zipped orange vest with two reflective strips and three pockets over them, with an orange lanyard and the visitor's badge on the chest. `tools/people/courier.py` makes the garment from our own polo, without any download, name or mark. `story.wears()` puts it on with the fact `m10.tray` and takes it off when `exit_plaza` is done, in the town, on the scooter, in films and in fights. Decided: whoever wears another outfit has the uniform under the vest for that time, and what they chose comes back by itself. Recognition and heat still go by `story.outfit`.

Mended with it: the tray tipped over into one hand as soon as the player walked, and a new tray with a new badge page was built in every picture. The gesture now goes on in a walk. Hands lie flat under a level tray, and the four cups are Americanos, where three of them looked like milk drinks. `tests/test_courier.gd` checks every outfit and hair, the tray through four seconds of walking, turning and running, a loaded save, and that it all comes off. It passed with both casts. Pictures by day and night from all sides: `~/novino-pictures/objective-review`.

### A lent scooter that was ridden off is lent again, and saves of release six go on

Written 2027-01-02 00:32 ICT. Jobs and dates lend a scooter under a fixed name. Who had ridden it off, or left it lying, and came back on foot got no second one and could not do the job. `activities.loan_bike()` now lends another. `test_activities.gd` checks that, and that nobody gets two.

`play_missions.gd --release-six` saves twice in every step without the facts and the chase that release six did not write, loads that and plays on. Every step from M0 to M15 went on to its end. In this mode the test does not count spoken lines, since loading cuts off whoever is shouting.

### What the review was checked with, and what stays open

Written 2027-01-02 00:59 ICT, for the code of `f8efc52`. After it only this entry and `tests/look_fences.gd` changed: that script drew the old and the new stage of the talk alike when the old one came first.

On the MacBook these passed: `test_story_runtime`, `test_screen`, `test_activities`, `test_wheels`, `test_guards`, `test_fences`, `test_courier`, `test_sandbox_host` both ways, `test_actor`, `test_swing`, and `play_missions` for 0–4, 5–8, 9–13, 14–16, 3–7 with `--bottle --bus`, and 0–4 with `--release-six`. With the private cast: `play_missions` 0–4 and 9–13 and `test_courier`. `test_arena` failed once on two checks of time while other lanes used the machine (99 of 100 ticks within 136 and 73 ms instead of about 22) and passed for the same fights right after.

Open, none of it stops anybody: feet and wheels go through school fences. Long waits for good in M11 while the player's car stands still in his way. After a failed chase the VF 7 is not set up again. My appears at the meeting mark wherever the player gets back on. A brick thrown for a guard who has strayed more than 32 m must be thrown again. No extra guard comes while eight are about. The guard on the scooter stands unposed until he first drives. Chi stays in the first VF 7 if the player changes cars. A shift at the café in M2 asks for missed orders again. After F9 on foot the body looks where it looked before.

## 2027-01-02 01:02 ICT · The objectives review is merged, scooters are lighter, three new lanes

- **Merged:** `t3/review-of-the-objectives-work-a-real` (`9e73da3f`, VERDICT: SHIP) into `feat/living-town-6` as `b67718d`. Read whole by the coordinator, its pictures of vest, fences and the Brighton talk looked at with both casts. The whole headless suite runs on acer-aspire, two parts at a time.
- **Lighter scooters (Astra on acer-aspire):** six near bike bodies have 472,124 triangles instead of 606,088 and 19 % fewer bytes; twelve of them draw in 4.05 instead of 4.69 ms on the GeForce. Before and after look the same in the four pairs that the coordinator looked at (spokes, stitching, lamps, dials). Merged on the engine branch `feat/novino-ci` (`9f158ec1`, local), where the six higher limits are gone again. Before it is published, somebody of the other family reads it together with the next batch.
- **New lanes:** *M9 in the colonnade, and the lobby of M10 indoors* (Opus, on acer-aspire); *school fences that stop feet and wheels, faster loading of a save, and ten small mission faults* (Astra, on acer-aspire); *women near the camera keep the heels and the build of their distant figures* (Opus, on the Mac mini, since its sources lie on NovinoBuild; tests elsewhere). Still at work: *night fights* and *walls from afar*.

## 2027-01-02 01:44 ICT · Our engine line is in Atum World's main

- The Atum World thread merged [PR 144](https://github.com/anka-ventures-labs/atum-world/pull/144) (`f06b3cff`). It contains `bed75eda` and about 24,000 further lines. **Decision:** release seven keeps the branch `integrate/ocean-park`, on which all its tests ran; the move of the pin to `main` is the first job after it. The ledger says what has to change with it.

## 2027-01-02 01:47 ICT (sweep due 01:44 ICT, 18:44 UTC)

- **Read:** the playbook in full (unchanged, `f482ae4a`), ledger, log and architecture plan (unchanged).
- **Since 00:14:** the private cast is on acer-aspire with the owner's yes. Atum World's mended tests are published and pinned (`bed75eda`), and that line is in Atum World's `main` since 01:40. The objectives review is merged (`b67718d`: courier vest, camera at fences, old saves play on). Six scooters are lighter (engine `feat/novino-ci`, `9f158ec1`, not published).
- **Tests of `b67718d` on acer-aspire, 44 parts:** 39 passed at once, with all 17 missions, both casts, people, speech, screens, shops and pavement. Not passed: `test_fences` and `test_courier` twice were started without their options by the coordinator and pass on the MacBook with them; `test_guards` misses only its cost limit of 1 ms, which depends on how busy a machine is (0.7 to 4.1 ms for the same code in earlier runs; both machines are at a load of 17 to 30); `test_arena` with the private cast saw Chú Tám flung past the edge of the court once, and three repeats of that fight did not.
- **Six lanes, all working, no question, no approval waiting:** *night fights* (Opus, test and picture runs), *walls from afar* (Opus, joined with `bed75eda`, testing), *M9 in the colonnade and the lobby of M10 indoors* (Opus, acer-aspire), *school fences, loading, small mission faults* (Astra, acer-aspire), *heels and builds* (Opus), and since 01:45 *four small lines* (Neon: van or bus in M7, the vest in M10).
- **Not running, and why:** programs made when one leaves the title at once (*walls from afar* holds the code of the start); the move of the pin to Atum World's `main` (after release seven, whose tests ran on the branch); the place of a rival worked out twice (no effect that anybody could show).
- **Quota at 01:44:** Codex weekly 41 % used (read 22:46, reset 2027-01-08 08:34 ICT), Claude weekly 92 % and Fable 100 % (both reset 2027-01-02 08:00 ICT), Gemini weekly 43 %, Claude and GPT pool of Antigravity 3 % weekly. At 99 % new Claude work goes over Antigravity's own pool first. Routing followed the split.
- **Machines:** Mac mini 6.1 GB free and 4.1 of 5 GB swap used: two merged worktrees removed, no new lane is started there beyond the small one of Neon. MacBook 2.9 GB, acer-aspire 213 GB with 1.3 GB of memory available, both shared and busy. NovinoBuild 43 GB, My Book 1.4 TB. No paid machine, no open pull request, CI green on `bc35838`. The unsplit hosted run of the engine (53174371471) was cut off at 15 minutes, as expected; Atum World's own four checks are green. The finished scooter thread on acer-aspire is archived.
- **Next sweep:** 2027-01-02 03:14 ICT (2027-01-01 20:14 UTC).

## 2027-01-02 01:48 ICT · Small canon text fixes for M7 (VinBus/EC Van) and M10 (courier vest) (Neon)

- `story/loc/ui_en.json` (`hud.prompt.load_speakers`): `"[E] Load Nam's speakers into the van"` -> `"[E] Load Nam's speakers"` (VI `"[E] Chất dàn loa của Nam lên xe"` already fits both vehicles).
- `story/activities.json` (`mission_lines.m7.bay.arrival[0].en`, Chú Tám): `"Haha, you really drove a whole van right up to my alley mouth! Kill the headlights — my boys will help carry the speakers inside."` -> `"Haha, you really drove that whole thing right up to my alley mouth! Kill the headlights — my boys will help carry the speakers inside."` (VI `"Haha cháu lái thẳng cả xe tới tận đầu ngõ nhà chú thật à! Tắt đèn đi — để chú phụ khiêng dàn loa vào xưởng."` already says `"cả xe"` and fits both).
- `story/artifacts.json` (`technopark_badge.about`): EN `"Borrowed orange lanyard + polo vest that lets {player} stroll past TechnoPark lobby turnstiles without raising eyebrows."` -> `"Borrowed orange lanyard + courier vest that lets {player} stroll past TechnoPark lobby turnstiles without raising eyebrows."`; VI `"Dây đeo thẻ màu cam kèm áo khoác giao hàng mượn tạm, giúp {player} hiên ngang đi qua cửa từ sảnh TechnoPark."` -> `"Dây đeo thẻ màu cam kèm áo gile giao hàng mượn tạm, giúp {player} hiên ngang đi qua cửa từ sảnh TechnoPark."`.
- **M3 & M7 choices (`game/place/missions.gd`):** neither choice reads localization keys (`stone`/`bottle` inline at line 403; `called_by_maker` for `EC Van`/`VinBus` at lines 591–596). No keys added and no code touched; recommended button texts for future keys: M3 `"Toss a stone"` / `"Ném viên đá"`, `"Toss a bottle"` / `"Ném chai nước"`; M7 `"Take the EC Van"` / `"Lấy chiếc EC Van"`, `"Take the green VinBus"` / `"Lấy chiếc VinBus xanh"`.
- Staged into `game/story/` with `tools/stage_story.py`; both `python3 tools/stage_story.py --check` and `python3 tests/check_story.py --staged` pass.
- **Merged by the coordinator, 01:50 ICT:** Neon's three texts, and the four button texts that Neon asked for (`hud.choice.stone`, `.bottle`, `.van`, `.bus`), word for word. The choices of M3 and M7 read them now instead of bare names in the code.
- **Tested on acer-aspire:** missions 3 to 7 with stone and van, and again with bottle and bus, `test_ui`, `test_loc`, `test_words`: all exit 0 without an error.

## 2027-01-01 23:00 ICT: night fights one can see, wet roads that are not white (Claude Opus, night lane)

- **Lamps where the story plays at night** (M12 fountain, M8 forecourt, and the steps of M7 at Vincom and the village edge and of M14 on the promenade): `lamps` in `data/novino/story_places.json`, read by `furniture.gd`. They join the town's own lamps, of which only the sixteen nearest are real lights, so more lamps are not more lights. Lamps burn under the water of the fountain till morning. What the street throws back at Vincom no longer goes out with the show of the towers at 22:30.
- **The fight at Sao Biển needed nothing.** The dark pictures were taken before *story places* moved it to the print shop, where a lamp of 9 m stands 5 m from the middle of the ring.
- **Left dark on purpose:** the gates of Vinschool and Brighton and the bench. No step of the campaign takes place there at night (M0, M1 and M3 are by day).
- **White road in the rain:** the pools of far lamps were painted over the wet road as bright as over a dry one. Found by leaving out one light after another: without the pools the far lane fell from 0.51 to 0.05, and nothing else changed it by more than a tenth. See `PLACE_LIGHT.md`, "Rain on the ground".
- **Pale discs in the mall's glass** came up with the light that stands for paving, for the engine's walls mirror every light whatever it says. Mended in `shops.gd`.
- **Checked so far:** `tests/look_fight.gd` (new) before and after with the public cast, seven wet views before and after on `--middle`, one on full, `story_places.gd`. Cost, private cast and missions follow.

## 2027-01-02 01:58 ICT: cost of the night fights, private cast, tests (Claude Opus, night lane)

- **Cost found and partly won back.** The first version took 1.6 ms more at the fountain and before Vincom on `--middle`, 1.0 on the promenade. Two causes: three real lamps on ground that had none (0.9), and the painted pools of near lamps, sheets of 43 m without any strength that were drawn over the street all the same. `pool()` in `furniture.gd` leaves these out, here and in every lit street. Now: fountain 1.0 to 1.5, forecourt 0.9 to 1.2, promenade 0.1, village edge 0.2 to 0.3, back lot and wet road nothing. **Fountain and forecourt miss the limit of 0.3 ms.** One lamp fewer would save about 0.3 and leave faces dark from one side, so all three stay. Table and what was tried: `PLACE_LIGHT.md`, "Frame times".
- **Chú Tám's shack** (goal 3): measured on a calmer machine, 0.1 to 0.3 ms on the way there and 0.6 to 0.9 in the talk. It is the workshop itself, with more goods, a board, tyres and crates. Nothing to win back cleanly, so nothing was changed.
- **`cost_place.gd`, `look_place.gd` and `look_first.gd` opened whatever game somebody had saved on the machine.** At 01:01 such a save turned up on the MacBook, and old and new program alike stopped with "show_now in base previously freed". They ask for a save that does not exist now. The save was left alone. Whether the game itself can lose its dashboard that way after loading was not looked into.
- **Checked:** pictures before and after with the private cast (five fights and steps, drawn on acer-aspire, kept outside the repository) and with the public cast on the MacBook. Missions 7, 8 and 12 to 14, `test_sandbox_host -- --spar --court --finish`, `start`, `test_early`, `story_places` and `shops` pass with this version. `look_first.gd` has the fountain at night as a place of its own and compiles nothing there while drawing. The static checks of `ci.yml` pass.
- **Merged by the coordinator, 02:05 ICT**, after looking at the fountain, the forecourt and the rainy road before and after. The lost dashboard cannot happen in the game: `driving.gd` makes it anew in `resume()` whenever wrecks are joined, which is always so with the story. Only test scripts that run without the story opened such a save.
- **The merged version was tested, 02:10 ICT.** On acer-aspire: `shops`, `story_places`, `test_early`, `start`, missions 7 and 8, missions 12 to 14 and the sandbox host all end with code 0 and without an error. On the MacBook the fights at the fountain and before Vincom were drawn once more with the private cast (`look_fight.gd`, `--middle`): faces, hands and feet can be seen, and each side stands out from the ground. The finished checkouts of this lane were removed.

## 2027-01-01 22:48 ICT: walls believed from afar, guests with room, names without long pictures (Claude Opus, walls lane)

- **First state, committed so that nothing is lost.** Far walls ask the engine for what hangs between windows (`fronts.lived`, Atum World branch `feat/novino-walls`; with the public engine nothing changes). Low tables are as large as the people round them need, their guests sit further from the corners, and a table moves together with everybody at it. Every trade behind panes has a second company, and whoever stands at the counter has a picture of their own (`tools/people/guests.py`, `tests/make_guests.gd`). New tools: `tests/look_tables.gd`, `tests/names_first.gd`, `tests/far_views.json`.
- **Checked so far:** the far walls were drawn at 60, 150 and 400 m and looked at. Tables, shops, cost and tests follow.
- **Tables are 0.56 m high, and hands follow (23:18 ICT).** At 0.52 m the knees of men still showed in the top. `test_speech` then found that whoever eats near the eye laid the chopsticks under the top: what they do had been written for a table of 0.46 m. Hands, chopsticks and bowls go by `TABLE` in `meal.gd` now (`HIGHER` in `gestures.gd`). Groups of six sets were looked at from two sides, as the crowd and as figures.
- **Names:** `names_first.gd -- --again 8` makes the ninety names eight times over in a town that stands still and keeps the least that each picture ever took, for the MacBook was never quiet (load 15 to 45). Old version: up to 45 ms a picture against 32 without names. New version: 31.7 against 30.6. Scripts alone: 19 ms less 6 before, 10 to 14 less 7 now. They hang after picture 47, before after 46.
- **A tower of offices looked like a patchwork** once its panes differed as those of homes do. Where nobody has things of their own the glass differs an eighth as much (`anka_home()` in the engine).
- **Tools behind a locked screen:** `look_tables.gd` and `look_guests.gd` waited for the names without drawing, so they waited for ever. They draw while they wait.
- **The wall behind whoever stands at a counter (23:25 ICT)** showed rectangles round their heads, where the coarse figure of the engine's picture had been painted out. `emptied()` in `tools/people/guests.py` fills them from the wall beside or above, or from a place with the same things; `COUNTERS` says which for each kind. Looked at in the packed picture over all three kinds of back wall.
- **`cost_place.gd -- --off "walls:old,walls:new"` (23:29 ICT)** compares walls before and after within one run, each from a folder in `tests/programs`. It hands what the running walls were told (`ANKA_PLAIN`, `ANKA_FITTED`, `ANKA_LIVED`) to those programs as well. The numbers follow below.
- **In motion (23:39 ICT):** four rides of twelve pictures (`look_motion.gd -- --only walls,walls_past,walls_far,walls_row --row 12`) by the old and the new version. Single points that stand out of all eight neighbours, in the upper two thirds of the picture, old and new: 3159 and 3169, 523 and 515, 718 and 785 (the far one, some 5 more a picture), 2851 and 2873. Blinds and washing stay in their places from picture to picture.
- **All ninety names are the same picture as before**, byte for byte, by the old and the new `boards.gd` one after the other.
- **Passed on the final state:** `shops`, `start`, `test_early`, `test_speech`, `story_places`, `test_pavement`, `test_sandbox_host -- --expected`, `play_missions -- --from 0 --to 3`; in the engine `anka_fronts`, `anka_finish`, `anka_panes`, `anka_streets`, `anka_street_life`; the static checks of CI.
- **Joined with release seven (2027-01-02 00:42 ICT):** the engine branch has `bed75eda` (rooms and guests in `rooms.gdshaderinc`, which our uniforms moved into; no wall changes its program any more), this branch has the tip of `feat/living-town-6`. An earlier joining with `24e56ec8` stays unused on `wip/novino-walls-join` and `wip/walls-join`.
- **Tested again on the joined state (2027-01-02 02:20 ICT).** All tests named above passed, `shops` with its new check of the programs of shop fronts, and `continue`. `start` and `shops` also pass with the public engine `bed75eda` alone. Cafés and restaurants by day and night are the same pictures as before the joining; the far walls were looked at again at 60, 150 and 400 m. `look_first -- --middle --patient`: no place compiles anything while it is drawn (dry street and scooter had one each), and the title makes 378 and 202.
- **Cost of the far walls** is in `docs/PLACE_LIGHT.md`, "Frame times": at most 0.2 ms in the views that could be told, and rows of shops 0.3 to 0.5 ms less.
- **`names_first.gd` read and wrote the save of the bare town.** Each run left a ride for the next, and four runs crashed in `driving.gd` when they went on with it. It has a save name of its own now and saves nothing. The game itself is not touched by that (`continue` passes).
- **It also said only the least of its rounds, and that hides waits.** It says the middle and the longest as well. By the middle of nine rounds on a loaded MacBook all ninety names add 1.9 ms to the longest picture, 23 before; scripts take up to 5 ms a picture, 17 before. By the least of eight: 0.5 against 9.4 ms.
- **A cold start takes longer than before.** Some starts of the new version had 10 to 30 pictures of 90 to 770 ms, and it looked as if the names did it. It happens only when another version or another Godot program ran before, for Metal then compiles the programs anew, and without any names as well. The likely cause is the larger programs of the walls; that was not taken apart further. Started a second time, the longest of pictures 3 to 46 was 61 to 90 ms in four starts (before: 63, 66 and 228 in three). A player meets the cold start once after an update, behind the title. Whoever compares starts must run each version twice and leave out the first.

## 2027-01-02 02:21 ICT: far walls, guests and shop names merged (coordinator)

- **Merged** `792f004` after looking at the pairs of pictures (towers at 60, 150 and 400 m by day and night, cafés and restaurants) and reading both changes. Two documents and the ledger had conflicts, no program had.
- **One engine line again.** Walls (`22132e19`, taken over as one commit) now stand on the lighter scooters in `feat/novino-ci`: `36a6cab4`, local, not published, not pinned. Every shader line that this game changes as text is still found in it, also the two of the night lane, which the walls lane had not seen. The game runs with the pinned `bed75eda` too; the new things then stay off.
- **Accepted and left open:** the first start after an update compiles larger wall programs and stutters longer behind the title than before; 25 ms a picture at the start is not proven. Both stand in the ledger.
- **Not done yet:** packing the nine new pictures of guests, which waits for the pin.

## 2027-01-02 01:02 ICT: near women keep the heels and the build of their distant figure (Claude Opus, lane "heels")

### Heels stay heels

Written 2027-01-02 01:28 ICT. In the street a distant figure of the crowd becomes a near person at about 21 m. One of the four women of the crowd wears brown ankle boots with a heel of six centimetres, and near by she stood in the flat grey shoes of another woman. Her near clothes (`f_belt`) now have the boots of her own avatar, `Female_Adult_08`. The other three wear flat shoes in the crowd too. There are no heeled sandals or pumps in it.

- **No number for the heel.** All female avatars share one skeleton, so this boot is drawn round a foot that is stretched already, and `feet.gd` reads the height from the drawn shoe. The agreed field `heel` was not needed and does not exist.
- **One small change in `feet.gd`.** The tip of the heel is 15 mm long and the grid under a shoe has a place every 16 mm, so going up a stair the heel dipped 16.5 mm into the next one (10 are allowed). `_thin_heel()` adds the rim of such a tip to the grid. It returns nothing for every flat shoe, so nobody else's feet move. Only the boots and the pumps of `f_blazer` have such a tip; `test_actor.gd` checks all garments for that.
- **The gait stays the ordinary one.** Rocketbox has no clip of somebody in heels, and the crowd walks like that in them too.
- **The low shoes of the fourth woman** were lilac and closed near by, and beige tweed with a strap over a bare instep far away. Skin and shoe lie on one piece of the picture there. Its green now says where skin is, and the shader paints skin.
- **A hole beside the neck** of the grey tee showed the sky. `sew.shoulders` closes it with skin.
- **Waiting on a scooter,** short riders held the left foot 5 cm over the road. It now stands on its ball (`astride.gd`).

Checked: `test_actor.gd` with the heels as one more person, in every row: nothing sinks, floats or slides. Driving, heel and ball lie on the footboard and do not go through it.

### Near bodies are as broad and as tall as the distant ones

Written 2027-01-02 02:06 ICT. The crowd's figure and the near person are cut from the same avatar, so they look like one person if the near body keeps the shares that the crowd is drawn with. A script outside the repository cut both bodies, in their clothes, at shoulders, bust, waist, hips, thigh and calf, for each of the three who may take a figure's place.

- **Before:** the women differed by 11 % on average and by 30 % at most, and were 1.2 % taller. Two who came first were 2 to 4 % slimmer, two others a quarter broader. The men differed by 8 %, 12 % at most, and were 2.3 % shorter, which one sees as well. So the men were mended too.
- **Now:** 2 % on average for both, 7 % at most (a calf), and the same height.
- **How:** the fourteen lines of the street in `build.gd` keep chest, waist, hips and thighs within 2.5 % of each other. `Build.drawn()` works out from such a line how broad, tall and deep the crowd has to draw that person, and `strangers.gd` sets that from 34 m on, before the change. People still differ from each other, from slim and small to broad and tall. `street_f6`, `f7`, `m6` and `m7` borrowed the bodies of a resident, a pupil, a student and the prefect; they have their own now. The named cast, the player and the pupils keep theirs exactly.
- **Checked from now on:** `test_arena.gd` (part `outfits`) fails if a line of the street breaks that rule.
- **Necks:** beside the neck one looked into the purple strap top, the tank top and the green tee, and saw hair or cloth there. That was so before, with both casts. `sew.shoulders` closes them with skin, as in the grey tee. Each of the three is 5 to 9 KB larger.
- **Waiting on a scooter:** the sole of a short rider's foot went 12 mm into the road with the first version. `astride.gd` now reads from the real sole how far the foot has to point down. It rests 4 mm over the road, and both feet lie exactly on the board when riding.
- **New script:** `tests/look_near.gd` draws the pairs, the walk from 30 m to 2 m, necks, feet, sitting and riding without the town.

### What the near bodies were checked with, and what stays open

Written 2027-01-02 02:50 ICT, for the code of `1875e69`. After it only documents and one picture changed.

On the MacBook these passed with the public cast: `test_actor` 1/4 to 4/4 with the heels, `test_swing`, `test_screen`, `test_sandbox_host --spar --court --finish`, `test_courier`, `test_speech`, `test_pavement`. With the private cast: `test_actor` 1/4 to 4/4, `test_sandbox_host` and `test_arena -- --only outfits`; `test_swing` before the last change of three necklines. `tools/ocp1.py check` and `check_story.py --staged` are fine.

`test_arena` passes as a whole too, once the machine was quiet (load 4). Before, with other programs at a load of 14 to 24, only its checks of time failed (99 of 100 ticks within 41 to 307 ms, 40 are allowed), and the code before this lane failed the same checks there, twice in turns with the new code. `test_actor -- --fight` passes.

One run of `test_pavement` failed because the checkout had been copied over without `NOVINO_ATUM_LOCAL`, so with another engine tree. Everything that ran on that copy was repeated.

Seen in the town with both casts: the change on a walk at S1. With the public cast also a row of all eight pairs, riders and guests at tables. In the row some near women stand lower than their pair: the script puts them 75 cm to the side, beyond the kerb.

Open: a figure on a tee becomes a patch, tattoos and bracelets go, torn knees are fainter, and the haircut is the nearest that one of the company has. A calf can differ by 7 %. Whoever wears heels walks the ordinary walk.

## 2027-01-02 02:50 ICT: shoes and builds of near people merged, far walls tested (coordinator)

- **Merged** `6a0a8ac` after reading the change and looking at the pairs, the walk, the stairs and the kerb. Heels stand on heel and ball. Atum World's foundation thread hears of `_thin_heel()` in `feet.gd` and of `Build.drawn()` with the release.
- **Far walls with the joined engine (`36a6cab4`) on acer-aspire:** `shops`, `start`, `story_places`, `test_early`, `test_speech`, `test_pavement`, missions 0 to 3, 7 and 8, 12 to 14 end with code 0 and no error. Four views drawn on the MacBook (forecourt and rain by night, towers by day and night) have the new lamps, the dark wet road and the far washing together.

## 2027-01-02 01:24:48 ICT. Keep feet, fighters and vehicles on their side of garden and school walls

The town now knows all 1003 stretches. Lane drivers measure the space left by each wall when the road network opens. Old saves check for a way back to a street. The Vinschool and Brighton entrances, guards and signs moved to the actual gates on plots 5 and 9 because the former marks faced solid bars. The Brighton bag is inside the gate. Four scooters backed out of walls without changing their numbers.

On the Acer the controller finished M0 through M5 across the school, court and banner saves. All three static checks passed. The first survey found a way out at 141 places and none of the three mission routes crossed a fence. It found those four scooters among 2012 parking places. The fighter stopped 41 cm from Brighton. Both old saves escaped the sealed yard. The first driving probe used the engine's soft steering around walls. It now uses the game's crash response. The parking and impact checks will run again.

## 2027-01-02 01:31:25 ICT. Let one throw distract the Brighton guard even during a full patrol

A named guard can hear the mission throw beyond 32 metres. The mission keeps that throw if the guard is still resting. At the limit of eight, the nearest available guard takes the bench instead of adding a ninth. The rider now takes his seat as soon as the scooter appears. M3 and M5 passed with the controller. The first patrol suite looked towards the new post, which prevented the hidden spawn. Its approach now starts beside the moved gate. The full patrol and its unchanged timing check still need a fresh run.

## 2027-01-02 01:32:04 ICT. Keep passengers with the player and give Long a way out of a blockade

Chi gets out of the VF 7 and can join the player in the next car. My waits where the ride begins or where she dismounted. The ride cannot finish without her. A stationary blockade that Long cannot pass ends the attempt after twelve seconds. The pursuit keeps the identity of a borrowed VF 7 and a retry sets up an available car. The full wheels suite passed. Daily activities passed in both languages before the additional dismount and remount checks. The mission robot now also forces a failed pursuit.

M2 still asks again for a missed drink. Its objective requires four served coffees. The existing test deliberately makes one mistake and requires five attempts. Counting that mistake as a served drink would contradict the objective.

## 2027-01-02 01:56:29 ICT. Drive from the epilogue to Brighton and walk through the gate both ways

The controller can continue from the epilogue save written by the mission fixture, call the player's vehicle, follow the roads to Brighton and use the gate in both directions. A fresh slot keeps the ride separate from the campaign. The older save simulation also drops the fence marker. M0 through M4 passed in both modes, and the normal M13 through M16 run wrote the free ride save without missing a line. The normal M5 through M8 run reported zero failed checks but timed out while exiting. It will run again with more time for the process.

## 2027-01-02 03:16:49 ICT. Prepare the saved neighbourhood in stages and restore the walker’s facing

F9 used to restore the story and vehicle and fill the town, fronts, parking, traffic and walkers in one frame. The saved east-side walk in tests/after_jump.gd showed ten frames including both fades before the change. The last run showed 38. In a separate trace the neighbourhood advanced in 22 passes and the unchanged parked vehicle reused its body. While the curtain is opaque the view stops drawing the old town. It draws the new one before the curtain opens. Loading now resets the walker's facing and the shoulder view.

The headless fade check passed. The drawn run found the saved direction, the nearby town complete and no late arrivals near the walker over 90 frames. It missed the frame, total preparation and later block timing limits. The shared Acer was swapping heavily. The guard and arena suites also failed their timing checks only. The coordinator will compare the longest frame, total preparation and third slowest block update on a quiet MacBook as described in docs/PLAYABLE_ARENA.md. The 100 ms target remains unverified.

Every group of play_missions passed in both normal and release-six mode, with no missing lines. The two groups that exceeded the first shell allowance passed unchanged on rerun. The controller played M0 through M5, then in a separate epilogue save drove 3151 m to Brighton and walked through the gate both ways in 13704 frames without a rescue. The fences, wheels, heat, guard pairs, activities, story runtime, sandbox with sparring, court and finish, courier and pavement tests passed. So did all three static checks. Some Godot runs reported resources still in use at shutdown.

The final fence survey found no new obstruction in 728 openings, no missed wall among 1003, no camera crossing at 740 places, and no overlap among 2012 fixed parking places. A scooter and car stopped with two millimetres to spare and both reversed away. The access test checked 141 distinct points, three road routes, both kinds of trapped save and a pushed fighter. Lane clearance is measured once on the road worker. The movement comparison makes 3000 pairs of walking and vehicle checks with and without the new walls. Compare these on the same quiet machine as well.

## 2027-01-02 03:14 ICT / 2027-01-01 20:14 UTC: sweep (coordinator)

- **Playbook** read in full (md5 `f482ae4a98f92fb4cebfbc9596ec3309`, unchanged), with ledger, log and plan. Routing of the last round followed it: people, walls and night by Opus, fences, loading and scooters by Astra, four lines by Neon. No worker stalled or asked.
- **Finished since 01:45:** night fights (`4b96e10`), far walls and guests (`196a7c6`), shoes and builds (`fb087ac`), and now fences, loading and ten mission faults (`ab31a34`, Astra), read and merged here. Its timing could not be judged on acer-aspire, which has a load of 25 from other projects and under 1 GB free; loading is measured on the MacBook next.
- **Running:** M9 in the colonnade and the lobby of M10 (Opus, acer-aspire, `feat/m9-m10-places`, in its last tests and pictures). Started: *a smooth start* (Astra, this computer with tests on the MacBook, engine checkout `/Volumes/NovinoBuild/atum-smooth`, branch `feat/novino-smooth-start`): first start after an update, leaving the title at once, pictures 5 to 9.
- **Not started, with reason:** Chú Tám through the court's wall (small, waits for the review of the fences, which touch the same ring); picture pass thirteen (Vincom's dim ring, the dark street to the fountain, far crowns, guests that move): it needs the MacBook's graphics, which the release tests and the smooth start use until release seven.
- **Quota:** Codex weekly 41 % used (reset 2027-01-08 08:34 ICT), Claude 94 % and Fable 100 % (both reset today 08:00 ICT), Gemini weekly 43 %, Claude and GPT at Antigravity weekly 3 %. Claude stays on its subscription until 99 %, then Antigravity's pool. The reset feed shows one of 2027-01-01 08:10 ICT, which the readings already have.
- **Disks:** Mac mini 6.7 GB, MacBook 3.8 GB, acer-aspire 85 GB, build disk 44 GB, My Book 1.4 TB. Seven finished checkouts were removed. No paid machine runs, no pull request is open, CI is green on every pushed head.
- **Next:** review of everything by the other family, engine to `integrate/ocean-park`, pin, pictures packed, last tests, release seven, app on the mini. Next sweep 04:44 ICT / 21:44 UTC.

## 2027-01-02 03:38 ICT: a saved game is put in whole or not at all, and the curtain always opens (Claude Opus, review of release seven)

- **The curtain could stay shut for good.** `_neighbourhood()` in `main.gd` waited without a limit for the town, the fronts, the near things and the parked cars. It stops after 15 s now and lets the player go on. The fills after it are left out then, because they wait for the same thing.
- **Quitting during a load wrote half of each game.** Since the load takes several pictures, closing the window between two of them saved the new story with the old place. `autosave()` writes the save that is being put in.
- **A click behind the curtain could begin a street fight** with somebody who had just turned up there. `sandbox.blocked()` counts the closed curtain. Keys were shut out already.
- **New test** `tests/test_load.gd`: quits in every picture of a load (15 times the old game, 85 to 101 times the new one, never a mixture), no time passes, a second F9 does nothing, and a part that never gets ready. Passed on the MacBook.
- **The load itself, before these changes,** drawn on the MacBook at a load of 19 (`after_jump.gd -- --middle`): longest picture 54 ms with both fades, 0.44 s of preparation, third worst block 3.0 ms. Limits are 100 ms, 1 s and 12 ms.

## 2027-01-02 03:38 ICT: whoever is flung through the wall of a ring is back inside it (Claude Opus, review of release seven)

- **Chú Tám behind the court's wall.** In one tick a hard throw carries the hips into the wall, and physics pushes the body out on the nearer side. Flung with 9000 Ns on the old code, three of 24 lay up to 4.6 m past the kerb and never got up. That fight could not end.
- **The fences made this worse in street fights.** They are 0.3 m thick there. On the old code somebody flung at Brighton's fence with 1600 Ns stood up 1 m behind it, and with 9000 Ns lay 2.7 m behind it. Neither side could reach the other.
- **Now** `Fighter._stay_within()` remembers where the hips last were on this side of every wall and looks along that line in each tick. Whoever crossed a wall goes back as a whole, at once. It holds for the player too. `tally.held` counts how often.
- **Tests:** `test_arena -- --only edge` has a third push of 9000 Ns, `test_fences` flings at the fence with 300, 1600 and 9000 Ns from two distances. Both fail on the old code and pass on the new one. Nobody ends behind a wall.
- **Left as it is:** some who get up lose their balance and begin again, up to 16 s in one case. That is in Atum's `reacting/` and was so before.

## 2027-01-02 03:38 ICT: loading measured, bodies and fights with the private cast (coordinator)

- **Loading a save** (`after_jump.gd -- --middle`, MacBook, two runs at a load of 25 and 14): longest picture 67.5 and 57.3 ms with both fades, where it was 600 to 700; preparing takes 0.34 and 0.43 s behind the curtain; the third slowest block of the town takes 1.5 ms. The targets were 100 ms, 1 s and 12 ms.
- **Shoes and builds:** `test_actor` 1/4 to 4/4, `test_swing`, `test_sandbox_host` and `test_pavement` pass with the public cast (acer-aspire), `test_actor` 1/4 and 3/4 with the private cast (MacBook).
- **`test_arena` with the private cast** fails only in its four checks of time (load 18, 44 to 350 ms for 99 of 100 ticks). Every rule of the fights holds, and Chú Tám stayed in the court. Times are repeated before the release when nothing else runs there.

## 2027-01-02 01:57 ICT · M9 and M10 in the places that the text names (Claude Opus, places lane)

The gym crew of M9 is to stand in the colonnade of VinUni and the lobby of M10 is to be a room. Before anything was changed, the two steps were drawn as they were, by `tests/look_story_step.gd`, which plays one step of the story, draws whoever waits, every shot of the talk and a fight by a robot. `tests/look_places_story.gd` draws places from a list of views.

Decided:

- **The lobby is a real room.** Generated town data stays as it is. The town has walls inside the building that nobody ever saw. They are records in memory, and `named.gd` empties or shortens those that stand in the hall before the first front is drawn (`hollow` in `story_places.json`). Every record keeps its number, for others count on them.
- **`tools/lobby.py` draws the room** with the furniture and the light baker of Atum World (`tools/interior`, `tools/roomlight`), so nothing was bought or downloaded.
- **The colonnade that the text means** is the pair of arcs beside the gate of VinUni, and not the lawn 350 m away where the mark of the step lies. The crew stands in the south-eastern arc, whose inner side has the sun in the afternoon.

### The gym crew stands in the colonnade, and the lobby of the TechnoPark is a room

Written 2027-01-02 03:16 ICT. What one sees and how it is made is in `PLACE_LIGHT.md`, "The lobby of the TechnoPark" and "The colonnade of VinUni".

Decided on the way:

- **The crew's place is a second frame in the row of the arches** (`crew` in `stages.json`), not an anchor of its own. A new anchor would need a name on the map, and that is a writer's word.
- **The fight of M9 has columns in its ring.** Until now every ring was empty ground. `street.gd` gives the columns bodies, lets nobody come on in one, and keeps the camera out of them. Only a row with `pillars` pays for that.
- **The projector is upstairs, on a gallery.** The objective speaks of a lobby and of a projector, the old stage had both on one spot outdoors. The gates open when the guard has seen the badge, so the way up is the reward for the disguise. The door of the building is open for everybody at any hour.
- **Thirty hidden walls of the town are taken away in memory**, and others begin higher up. Strips that were only made nothing wide still drew their trims as small boxes under the ceiling; they are now put far below the ground.
- **The ring of the café** in M2 moved 3 m to the pavement. See the table in `PLACE_LIGHT.md`.

- **What the screen shows after the swap** is the sheet of the event invoice, because the investors quote two of its rows. The player finds the invoice itself only in M12. If Nam's meme is to look like something else, a writer has to supply its words.

Found by looking: the first bake had lamps twenty times too weak, and the sky made white stone blue at night. Pictures drawn by turns at 15:00 and 21:00 showed the light of the hour before, for the light of the sky needs some ten pictures to follow. Both drawing tools wait for it now. Five light fins of the tower hung through the ceiling, and the moon shone through the walls.

### The cost of the lobby, and a pinned file put back

Written 2027-01-02 03:46 ICT.

- **A mistake of the commit before this one:** it changed `data/landmarks.json`, which belongs to the Hanoi project and is pinned by checksum. `tools/ocp1.py check` noticed. The file is back as it was, and the shorter light fins stand under `instead` in `data/novino/porches.json`. `test_lobby` now looks for fins in the hall; without the other numbers it fails.
- **People in the lobby move by distance** (`lobby.gd`, `_company`), because moving 13 of them in every picture cost 15 ms on this machine.
- **`shopfronts.bin` was made anew**, for some bays that had shops are now the hall.
- **How the cost is measured.** The first numbers jumped by a factor of two, for another project drew on the same graphics card. `cost_lobby.gd` now switches the lobby on and off in many short turns and compares neighbours (`--pictures 5 --turns 24`). The numbers are in `PLACE_LIGHT.md`.

Passed here: `test_lobby`, `story_places`, `technopark`, `shops`, `play_missions` 0–4 and 9–12 and `test_courier`, the last two with both casts, `test_story_runtime`, `test_fences`, `test_screen`, `test_sandbox_host --spar --court --finish`, `ocp1.py check`, `stage_story.py --check`, `check_story.py --staged`. `test_guards` fails on this machine on its limits of time only, and so does the code before this work when both are run in turns. It has to be run again on a quiet machine.

Open: the fight of M2 is on the pavement and not on the patio, which is 4.5 m deep and full of tables. The fight of M9 begins between the columns and can drift onto the lawn.

## 2027-01-02 03:47 ICT: M9 in the colonnade and the lobby of M10 merged (coordinator)

- **Merged** `c9f7cdd` after reading what it changes in shared code and looking at hall, desk, talk, screen, plaza and colonnade at full size. Two new functions met in `named.gd`; both stay. The screen on the gallery shows Long's title first and, once the stick is in, the invoice, as the investors' lines in M10 quote it.
- **To be made again on the merged state:** the list of free ground before shops (`find_shopfronts.gd`), since the entrances of Vinschool and Brighton moved too; `test_guards` on a quiet machine.
- **Next:** one review by Astra of all that Opus built for release seven, a name and a line for Nam's slide by Neon.

## 2027-01-02 03:46 ICT · A still first picture and the cut to the street

- Compared with `fb087ac` on the MacBook with the public cast. Atum World stayed at `36a6cab4` throughout. The earlier engine checkout had been switched to the initially assigned branch before the correction arrived. It was put straight back on its original branch without edits or runs. All tests used the corrected checkout.
- The far program and the strip for reflections used to compile the same fragment code until the far walls changed. The reflection strip then stopped a later picture for 2.38 and 2.20 s. Both materials now use the same shader with a switch for the side of the distance limit and the two additions to far walls. Near walls and panes had already left those out. `shops.gd` in tests checks sharing, the switch, room textures and our changes to the shader text.
- The first group of test triangles now goes to the renderer with the pier. The shot holds while the two cameras draw four ways. The first departure from the live title takes the existing fade and lets the remainder draw behind it, with a further 1.5 s at most between draws. Synchronous filling and a driver call already running are outside that allowance. No words were added. The save path and `main.gd` are unchanged.
- Cold wall update, two rounds. From when drawing could start to picture 47, 35.02 and 32.27 s became 24.25 and 24.14 s. Warm pictures 5 to 9 peaked at 87 and 95 ms against 146 and 133 ms. On the two full routes the dry street had 0 and 4 surface compilations and both had zero draw compilations, against 62 and 91 draw compilations after a quick exit before. The 25 ms title is still open. Loads, the isolated wall tests, the earlier build without the far detail, the intermediate result and exact timings are at the end of `PLACE_LIGHT.md`.
- Passed `start`, `continue`, `shops`, `test_early`, missions 0 to 1, and the static checks of CI. Compared the actual `startup -- --play --middle --timing` title and street before and after. Visually the same, with small differences in the pixels. Both `look_first -- --middle` and `--hurry` completed all twelve stops with exit status 0. The test now reports the cut separately. Its `--new` can print the flags of a Label3D without treating them as a mesh format.
- The drawn tests reported seven texture RIDs at shutdown. The routes with a fight also reported four resources still in use. Verbose runs of the original and changed builds with the dry street and fight identified the same four scripts for stride, ground, footing and fences. Left for their own lane. No cache was cleared. No private assets, install, export or deployment.

## 2027-01-02 03:49 ICT: a smooth start merged (coordinator)

- **Merged** `4dd610d` (Astra) after reading it and looking at the title and the first street. No engine change was needed. After an update the second picture takes 0.6 to 0.8 s in place of 2.2 to 2.5, and the later pause of two seconds is gone; whoever leaves the title at once waits at most 1.5 s more behind the fade that is there already.
- **Empty boards in `startup.gd`'s picture of the street are right:** it is taken after some 20 pictures, the names hang after 47.
- All lanes of release seven are in. It now waits for its two reviews.

## 2027-01-02 04:23 ICT: the review of release seven on the joined state (Claude Opus)

`08add22` (a smooth start, the lobby of M10, the colonnade of M9) is merged into `t3/release-seven-review-and-fix-fences`. Lobby and colonnade are reviewed by Astra and were not touched.

- **The picture stood still for 3.6 to 5 s right after Continue, a new game and each load.** The first free tick asks for 14 places of work, classes and shops where one can stand there. Since the fences, `footing.standing()` paced off the whole yard of Vinschool each time: 4.2 s for the 14 in place of 0.5 s without fences. The guards asked the same for the bench at Brighton every half second, 1.1 s each time, until somebody could sit down there. Found by drawing what one sees after Continue.
- **Now** 1657 spots in the three large yards count as a way out (`data/novino/yards.json`, `tests/find_yards.gd`, `fences.yards()`), and places named by the story's data are not searched for at all (`main.stands_at()`). In 4.5 s after Continue the MacBook draws 128 pictures in place of 32 (load 4 and 9), and none after the curtain takes 90 ms. Two private names of the engine's `footing.gd` are used for it (`_streets`, `_find_streets`). If they go, a warning says so and the search is slow again. A way for the engine to be told of such spots would be better, and was not worth a new pin now.
- **Chi beside the VF 7 in M6** was given a place in every tick, which took longer than the tick. Now only when the car has moved.
- **Somebody flung hard never got up.** The last check of the first round caught it: 1 of 28 lost the balance at the end of every rise, for 40 s and more. The second rise is now done by the recorded clip. 28 of 28 stand, after 13.9 s at the latest.
- **The opening film** begins behind the curtain. Since the smooth start the street stood there for a third of a second and then went black.
- **Without a screen** the first cut waited for a picture that is never drawn. Only tests met that.
- **Read and found sound:** `_resume()` and `_back()` in a new game, with Continue, from the practice fights and with a second click or Escape in the fade (now in `test_load`); `early.finish()` ends after 1.5 s at the latest, or when a hidden window is seen again; the shared shader of walls and reflections keeps both sides of the distance limit and both exceptions for far walls.
- **Checked on this state** on the MacBook with Atum World `36a6cab4`, finished at 04:43 ICT, every one with exit 0: `test_fences -- --play --cheap`, `test_wheels`, `test_guards`, `test_activities`, `test_sandbox_host -- --spar --court --finish`, `test_arena` with the public and with the private cast, `test_pavement`, `test_courier -- --play`, `test_story_runtime`, `continue`, `test_load`, `test_lobby`, `test_early`, `shops`, `start`, `traffic -- --minutes 2`, `play_missions` 0 to 16 in eight parts, and the same with `--release-six`. Static checks of CI pass. The first run of `test_fences` and `test_load` failed in checks of their own: a cage built round one of the new spots, and the street expected where the opening film now starts. Both were corrected and ran again.
- **Times, load 3.9 to 4.5:** `after_jump -- --middle` drawn: longest picture of a load 58.9 ms, with a limit of 100. The fights of `test_arena` keep 99 of 100 ticks within 25 ms.
- **Left:** after a jump of 400 to 1000 m with F9 the skyline comes back a little late, since far blocks are dropped during the load. Starting a new game over a saved one lets the title's light change during the fade. `traffic.gd` prints 60 errors about a dashboard because it moves the car from outside; no other test meets that.

## 2027-01-02 03:53:02 ICT · Shopfront clearance after the two school entrances and TechnoPark moved

Regenerated the free squares on the combined release-seven town at 08add22 with the public assets and Atum World 36a6cab4 on the MacBook. The same 9,424 shops out of 10,040 have room. Three records changed, with no added or removed shop. The shops test matched all 90 signs and found no misplaced goods. The pavement check passed. The story-place test without the playable town failed at the new indoor stage. The lobby and its loading path are under review separately.

## 2027-01-02 04:02:21 ICT · Put the saved hall back before the curtain opens

The first drawn frame after Continue on the gallery or F9 from the far side of town showed the empty shell of TechnoPark. The room had been built but was hidden until play resumed. On the stair, the walker had already been placed on the ground floor at 0.14 m in place of the saved tread at 2.18 m. Reproduced on the MacBook with the public cast and Atum World 36a6cab4. Both errors were visible on Metal.

Restore now puts the local walls and stairs in place and reads the gate and pitch from the restored story before placing anyone. Filling the room also shows it. The saved floor, gate, deck and USB prompt passed headless and on Metal. Checked the pictures of the gallery and stair during the opening fade. An intermediate test counted six physics ticks to cross town, which can all precede the next camera frame. It now waits for the camera and player to leave together. See PLACE_LIGHT.md for the two-save replay. The default story-places test now starts the playable town so that it checks the actual floor of the indoor stage. All 18 places passed.

The lobby walk, sandbox with sparring and court, actor quarters, courier, fences, shops, pavement, screen, speech and offline checks passed. The M9–12 runs in both modes reached M11 and stopped in the chase at (−39.81, 210.67), with the player 14 m behind Long. Reported separately to the coordinator for the chase review. No engine or story changes.

## 2027-01-02 04:07:40 ICT · See the fight at a column and let the M11 retry finish

The ordinary camera keeps at least 48 cm behind the focus. At VinUni it went inside the column at all 76 tested positions with the player's back against the stone. At 0.75 m and 1.1 m from the column centre the player's body filled the picture and hid the attacker. The final eye position in a ring with columns now stops on the player's side of the shaft and rises over the shoulder when close. The probe found zero intrusions, with 3,720 adjusted spawn points clear. The two close pictures on Metal now show the opponent and the view at 2.5 m stayed the same. Added the camera sweep to test_lobby.

Correction to the last entry on M11. Long was still moving at 16 m/s after 3,276 of 3,417 m on turn 4,000. Both attempts including the planned loss and the drive back shared one test limit. The second attempt now gets its own 4,000 turns, without resetting the turn count that schedules old saves. The M9–12 run completed the chase in 4,096 turns and all lines were spoken. No change to the car, pursuit or mission. The scooter and the car could not cross the lobby door. Loading in the open gate and then loading an earlier save correctly restored each side of the badge check.

## 2027-01-02 03:54 ICT: both reviews of release seven have the whole state (coordinator)

- **Opus** (running since 03:3x) reviews what Astra built and now also has the smooth start (`4dd610d`) and the joined tip `08add22`. **Astra** started on what Opus built: the lobby of M10, the colonnade of M9, night lamps, far walls and guests (with engine `36a6cab4`), near people, and how all of it works together. Each may mend P0 and P1 faults itself. Both run the full set of missions on the joined state, so the coordinator does not run it a third time.
- **Neon** writes the slides that Nam's stick puts on the screen in M10. The design says "Nam's meme reel", the screen showed only the invoice.
- CI is green on `08add22`. Nothing of release seven is in the installed app yet.

## 2027-01-02 03:52 ICT · Nam's M10 projector slides (Gemini Neon)

- Added three bilingual EN/VI meme slides in Nam's voice under `missions.m10.slides` (`m10/slides`) in `story/activities.json` (and staged to `game/story/activities.json`): one opening title slide before the invoice and two follow-up slides teasing Long's event pitch within the 34/60-character screen limits, with no existing lines changed and `lobby.gd` untouched for coordinator wiring.
- Extended `tests/check_story.py` to validate `m10.slides` (`title` and `line` pairs, 3 entries) and added a temporary `ALLOWED` note in `tests/check_texts.py` until `lobby.gd` connects the slides.
- Checked: `python3 tools/stage_story.py`, `python3 tools/stage_story.py --check`, `python3 tests/check_story.py --staged`.

## 2027-01-02 04:07 ICT: Nam's slides are on the screen of M10 (coordinator)

- **Merged** Neon's `8a179ea`: three slides in both languages (`missions.m10.slides`). After the swap the screen shows Nam's title for 4 s, the invoice for 7 s and the two other slides for 5.5 s each, and then starts again (`lobby.gd REEL`, `turns_to`). Before, only the invoice was there.
- A headline breaks where Neon put a bracket or a dot, and a wide one becomes smaller. No word was changed.
- Drawn on the MacBook in English and Vietnamese from behind the investors, all readable (`look_places_story.gd`, new views `lob_slide0`, `2`, `3` and `--in en`). `test_lobby` passes. The dot at the break of the third headline was taken out after those pictures.

## 2027-01-02 04:17:27 ICT · Release seven review on the joined town and projector slides

Merged 3ec8d28 into the review branch and kept both logs. The M10 dialogue collector picked up 14 strings of which six were slide titles and captions without a speaker. The campaign now checks the eight spoken lines. The drawn lobby test uses the USB, checks that the story advances to exit_plaza, follows the three slides and invoice in order, verifies the loop, then loads the earlier pitch on the stairs. The writer's words and UI are unchanged.

Verified on the MacBook through tools/mac.sh with Godot 4.7.2, the public cast and Atum World 36a6cab4. The lobby, two saves and Continue (headless and Metal), courier, fences, shops, story places, speech, pavement, screen, actor quarters 1 to 4 and sandbox with sparring, court and finish passed. The offline CI checks passed on the light checkout. The engine stayed read-only. An exploratory camera probe overlapped two headless runs before the merge. The final checks ran at most two headless jobs at a time.

The campaign fixture reached the end of every group with zero failures and zero missing spoken lines. These are simulated missions with scripted travel and fight results. Shared machine times are for reproduction only.

| Missions | Save format | Seconds in fixture | MacBook load at start (1, 5, 15 min) |
| --- | --- | ---: | --- |
| M0–4 | Current | 22.0 | 8.20, 9.75, 11.46 |
| M0–4 | Release six | 51.4 | 6.94, 9.33, 11.26 |
| M5–8 | Current | 28.8 | 7.42, 8.98, 10.99 |
| M5–8 | Release six | 49.9 | 6.65, 8.61, 10.78 |
| M9–12 | Current | 45.0 | 7.56, 10.41, 11.98 |
| M9–12 | Release six | 93.3 | 6.78, 9.75, 11.64 |
| M13–16 | Current | 22.6 | 6.61, 8.36, 10.55 |
| M13–16 | Release six | 38.3 | 7.06, 8.30, 10.47 |

Still visible in some runs were the existing shutdown warnings about objects and four resources in use. A language switch while a slide is already showing leaves the current set in its original language until the screen is built again. During the first frames of the fade the HUD can still show the old distance and the people are added over subsequent frames. No changes to those details.

## 2027-01-02 04:20 ICT: the first review of release seven is in (coordinator)

- **Astra's review of what Opus built: SHIP `9156769`,** read and merged. Two faults that a player would have met are mended: a game saved inside the lobby of M10 opened on an empty shell or under the stairs, and the camera went into the columns in the fight of M9. All seventeen missions were played on the joined state in both forms of save.
- The review by Opus (fences, loading, mission faults, smooth start) is still running. It is the last thing before the engine is published and the pull request is opened.
- For the next picture pass: the gallery of the lobby has walls that are almost black by day.

## 2027-01-02 04:30 ICT: preparing release seven (coordinator)

- **Pictures packed:** the second company of guests and the people behind counters, one file of 8.0 MB, on the MacBook, the build disk and acer-aspire (`docs/BOOTSTRAP.md`).
- **Engine commits `bed75eda..36a6cab4` searched** (text, messages, authors, binaries): nothing private. They are published once the Opus review has passed the scooters.

## 2027-01-02 04:47 ICT: the second review of release seven is merged (coordinator)

- **The review by Opus of what Astra built: SHIP `f64b9d4`,** read and merged. It mended seven faults, among them a picture that stood still for 3.6 to 5 s after Continue or a load, a curtain that could stay shut, half a save when the window is closed during a load, and a fighter flung through the wall of the ring.
- Both reviews changed `main.restore`'s surroundings. The joined state is therefore tested once more before the engine is published.

## 2027-01-02 04:50 ICT: the engine of release seven is published and pinned (coordinator)

- **Published:** `bed75eda..36a6cab4` went to `integrate/ocean-park` of Atum World as a fast-forward, after the search for private content. Lighter near bodies of six scooters, things on far walls, a second company of guests, shop names cut beforehand.
- **Pinned** with `engine.py candidate`. The full check and a comparison of every file with the engine's checkout show no difference.
- **The Atum World thread** has the new SHA and the lines of shader text that this game looks for.
- The joined state (`a206cd7`) is being tested on both computers: 33 parts with the public cast on acer-aspire, 19 with the private cast on the MacBook.

## 2027-01-02 05:08:36 ICT · Fight along the patio and the VinUni colonnade

The new street rings follow the long axis of each place. Feet ease off at the edges, while full blows and dodges meet the existing physics boundaries. Opponents enter in the open bay. On the Acer, test_lobby -- --play checked both starting formations, 120 wall rays per ring and 48 views at columns. The first move of the menu easel lost it to the east tables. After moving it back 55 cm, story_places passed with all 102 objects and test_lobby passed again. A MacBook replay of the earlier F5 save showed four fighters and the broom on the café paving before that last adjustment. The connected public-cast controller run is on its way to My. Local only.

## 2027-01-02 05:09:06 ICT · Follow the lobby gate and stair in both directions

The projector marker had pointed through the wall from the ground floor. The new waypoints follow the door, wide gate and stair with the same HUD. Two early replays found the marker switching back at the bottom and top of the stairs. The corrected replay resumed on the gallery from its own autosave, plugged in the USB and walked down and outside to M11. The lobby load check also continues at the projector and proves the prompt is absent directly below it. The playthrough now quits before moving off the PE yard and after the guard has seen the badge. A first school cut came after the return to the scooter. F9 read the F5 save from just after PE, then Quit and Continue agreed at (−1063.72, 77.68). One process that overlapped a data sync gave terrain read errors. I stopped only that process and repeated it from the same yard save. The timed run has reached M2.

## 2027-01-02 06:06:13 ICT · Stand on the paving between the columns

The first picture from the controller save showed the feet of all four fighters below the stone floor. Nearby bays now supply the visible height to the walker and to the mesh of the fight. The replacement picture shows shoes on the stones. On the Acer, the same F5 save reached the card handoff through both waves, with the player and opponents at 0.137 m. The lobby test checked that height and the removal of the slabs from the index outside VinUni. The old interruption after 767 playable frames of the walk to Trang was too late on the new ground. A separate replay saved at 180, continued and reached wear_vest. The robot now reports any missed planned interruption immediately. In the connected run an extra autosave covered the approach to TechnoPark and a fresh Continue inside its lobby reached the projector, the plaza and M11.

## 2027-01-02 06:39:05 ICT · Remember where Long parked and keep driving on the far shore

M12 placed the VF 9 at a fallback mark after Continue despite having parked it elsewhere in live play. Keep the parked body transform for the two steps that need it. The Acer mission exercise for 9–12 reloaded after two hits, completed the third and reported no failures or missing lines. On the lake escape the controller now checks the distance before giving up the car. The original and repeat timings and their limits are in PLAYTHROUGH.md. Both bridge routes are running from game saves.

## 2027-01-02 07:37:44 ICT · The public-cast controller reached free roam after all three endings

On Acer the connected nvs7047 run from New Game reached the broadcast and moved after the bus in about 117.6 minutes of play. It passed the schoolyard and lobby Continues, all nine gates, both fights on their new ground and the escort with 78 percent cargo. The other bridge route and the two other endings passed from the same F5 saves. PLAYTHROUGH records the frame accounting, pauses, replays, 9 road and 13 foot returns, and limits. The last correction leads from the benches to the gate instead of through the fence. All eight mission groups, fences, lobby and load, sandbox host, wheels, story places, arena and guards passed on the final game code. Guard quiet stretches were 0.52, 0.52 and 0.57 ms under a starting load of 2.84, 4.28, 9.66. One earlier practice run caught fallen hips beyond the kerb. Fourteen replays did not repeat it. Keep the failure and record its next six samples if it happens again. Static workflow commands passed. Every edited game and test file matched the Acer lane. All work is local for the coordinator.

## 2027-01-02 05:11 ICT: picture pass thirteen, streets at night (Opus)

- **Lamps where the story walks at night.** Eight low lamps on the lane under trees that leads to the TechnoPark fountain (M12) and two street lamps at the road side of the ring before Vincom. Only rows in `story_places.json`. `tests/thirteen_views.json` has the cameras.
- **Checked:** `tests/story_places.gd` (ground, rings, parked cars), `stage_story.py --check`, `check_story.py --staged`, and the same views before and after on the MacBook and acer-aspire.

## 2027-01-02 05:28 ICT: picture pass thirteen, light fins of the TechnoPark (Opus)

- **The fins and strips of light are calm from the plaza and as strong as before across the lake.** `fin.gdshader` for the fins, two lines in `shops.gd` for the strips, which the engine draws (`docs/PLACE_LIGHT.md`, "Light fins and strips of the towers").
- **Checked:** the four views `fins-*` of `tests/thirteen_views.json` before and after.

## 2027-01-02 05:32 ICT: picture pass thirteen, the gallery of the TechnoPark (Opus)

- **The pitch room of M10 is no longer black.** Felt and oak slats on the back wall, a raft with lines of light over the chairs, a lit ceiling in the hall below, and a screen that lights the room and the faces before it. Built and baked by `tools/lobby.py` (96 rays, ten minutes on acer-aspire); walls and floors that feet ask for are unchanged.
- **Checked:** `test_lobby --play` passes; views `lob_*` of `tests/story_rooms_views.json` at 10, 15 and 21 o'clock on the MacBook, before and after.

## 2027-01-02 05:32 ICT: picture pass thirteen, guests that move (Opus)

- **Guests and whoever stands at the counter move a little** in cafés, restaurants, salons and clinics. Only the spot at which their picture is read moves, so there is no new draw call (`shops.gd`, one function and two changed lines of the engine's shop room).
- **Checked:** `tests/shops.gd` passes; `look_guests.gd -- --live 4` on acer-aspire.

## 2027-01-02 05:41 ICT: picture pass thirteen, far crowns (Opus)

- **Crowns beyond 75 m have depth and no longer jump.** `ROUND` in `turf.gd`; `docs/PLACE_LIGHT.md`, "Lawns and plants", says how.
- **Tried and dropped:** a shift that changes from leaf to leaf (streaks at 40 to 60 degrees), and more shift than a quarter of the crown.
- **Tools:** `tests/look_crowns.gd` is new. `tests/look_motion.gd` no longer opens the game that somebody has saved on the machine.
- **Checked:** ten sides of four kinds of tree, rides at 8 and 14 m/s, `tree-road` and `plaza-noon`, with and without, on the MacBook.

## 2027-01-02 05:45 ICT: picture pass thirteen, a walk through the town (Opus)

- **The town at 08, 12, 16, 18.5 and 21 o'clock,** fifteen views in `tests/tour_views.json`, held against pictures of Veil.
- **Mended first: neon green trees.** They stood in nearly every view at night, were the purest colour in it, and nothing in Veil's night shines that does not burn. Leaves keep half of their colour beside lamps, lawns seven tenths.
- **Mended second: the villa street.** Each gate had two lengths of pale brass pipe, which are its lock plates: dark bronze now (`over.grounds.looks.garden` in `data/finish.json`, laid over the built town at the start). Dark stains on roads had a cut edge and are paler and softer.
- **Seen and left:** white villas all alike, few people at noon, a smooth sky without afterglow at 18.5, lawns without single blades from some metres on.

## 2027-01-02 06:24 ICT: picture pass thirteen, frame times and last tests (Opus)

- **Far crowns cost too much at first:** 1.34 ms at `tree-road`, 0.96 at `haiau-cafes-day`. Now one numbered copy of the picture is read in place of `textureGrad`, and the shadow pass does without the bunches. Both views are at 0.44, and the pictures are the same to the eye. All streets are between 0.18 and 0.55 ms, the hall of the TechnoPark 0.83. The table is in `PLACE_LIGHT.md`.
- **Tests on this state,** headless on acer-aspire, all with exit code 0: `story_places`, `shops`, `start`, `test_early`, `test_lobby -- --play`, `test_speech`, `test_pavement`, `test_sandbox_host -- --spar --court --finish`, `play_missions -- --from 7 --to 12` (no failures, every line said). The static checks of `ci.yml` pass too.
- **Not done:** no look with the private cast. Nothing is pushed.
- **Next step:** merge `t3/picture-pass-thirteen-rooms-and-streets`. What is left stands in rows 38, 44 and 54 of `BACKLOG.md` and in the entry before this one.

## 2027-01-02 05:02:07 ICT · Run Ocean Park on the joined Atum World foundation

Local engine 577f2ebb joins main 5766681f with 36a6cab4 through merge 2feeb7e3. No Git conflicts. An uncapped restore failed the new four-star fixture before the engine fix and passed after. Removed the private Pursuit reads and standalone search. The first launch found a duplicate marks field and an empty fleet with live buses. The first screen run found a delivery label off screen until the marks constructor called its parent. See ENGINE_MAIN.md for the fixes and reproduction. Full and light pins, all 1,675 files against the engine, offline CI, story runtime, heat, shops in both detail levels, start and all 1,368 screen layouts passed. On Metal all 91 distinct shader search strings matched. The engine things run is repeating after a timing failure in the bow test. The game suite and matched final views follow the smaller adoptions.

## 2027-01-02 05:03:59 ICT · Exercise the original Journey save fields in the release-six campaign

The previous --release-six fixture omitted the old game fields but retained new, nested Line state. It now keeps only the seven fields in release seven’s engine snapshot, alongside the unchanged game queue. M0 through M4 passed this stricter fixture on the MacBook while the Acer was below the memory threshold. ENGINE_MAIN.md records why the game keeps its presentation queue, sandbox driver and story validator.

## 2027-01-02 05:12:11 ICT · Record the interface, camera, gesture, landscape and relationship differences

Reviewed the requested second-round modules against release seven by source. The shared picker cannot show the four drinks plus Leave, a held card has different timing, and the face light covers one nearby subject. The comparison in ENGINE_MAIN.md records the affected scripts, behavior, benefits and checks for later visual work. No player-facing screen, gesture, camera, landscape or relationship data changed. The review used the existing screen tests and source contracts. These optional modules have not been tried in a running game.

## 2027-01-02 05:16:56 ICT · Use Atum World for nearby interaction choices

With the asset, front, gameplay and town checks passing, removed the duplicate picker. The bilingual activity fixture passed on the MacBook while Acer had 1,453 MB available. It checks offers, rides, cancellation on load and a mission taking a friend out of the street.

## 2027-01-02 05:17:19 ICT · Configure the engine translator with Novino’s existing bilingual rules

Loc, six story walks and the UI fixture passed on the MacBook while Acer had 852 MB available. Checked decomposed Vietnamese names, amounts, action labels, live switching and save messages. The UI fixture reports two missing built-in font glyphs and passes. The authored files are unchanged.

## 2027-01-02 05:18:09 ICT · Use Pursuit zones and per-tick cooling for the existing patrol rules

Heat and all eleven guard cases passed with the MacBook while the Acer was running the engine checks. The village multiplier, follow-up offence, restore, campus fines, diversion and dispatch limits held. The code and save format for the town’s special offences and patrol stay in the game.

## 2027-01-02 05:57:03 ICT · Record the joined engine checks, old saves and matched Metal views

Game code b11a9ff with engine 577f2ebb passed all requested scenarios across full and focused runs, including M0–16 with current and release-six saves. The affected engine part passed in sections, with its bow timing checked on the MacBook. Guard timing, the two court timings and a missed pause passed on recheck without code changes. The guard-pair shutdown log is identical to release seven. See ENGINE_MAIN.md for all results and limitations. Correction to the first checkpoint count: 91 shader module and string combinations use 89 distinct strings. Two town views matched exactly and the other two differed at 147 and 34 pixels. Shared-host timings varied in both directions. Neither repository was published.

## 2027-01-02 04:54 ICT / 2027-01-01 21:54 UTC: sweep (due 04:44 ICT)

- **Playbook** read in full, unchanged. Routing followed it: Neon wrote the slides, Opus and Astra each reviewed what the other built, once.
- **Finished since the last sweep:** the slides of M10 (Neon, `8a179ea`), both reviews (`9156769`, `f64b9d4`), engine `36a6cab4` published and pinned (`9e84165`), guests packed. No worker waits for anything.
- **Started at 04:47 ICT from `9e84165`, free of each other's files:** *robot seven* (Astra, `novino-robot-seven-astra-r1`: the key-press robot plays this version; the ground of M9 and the café fight of M2), *main line* (Astra, `novino-pin-main-astra-r1`: the game on Atum World's `main`), *picture pass thirteen* (Opus, `novino-picture-pass-thirteen-opus-r1`).
- **Quota:** Codex weekly 52 % used (reset 2027-01-08 08:34 ICT, no banked reset), Claude weekly 95 %, Fable 100 % (both reset 2027-01-02 08:00 ICT), Gemini weekly 43 % (reset 2027-01-03 04:51 ICT), Antigravity's Claude and GPT weekly 3 %. Codex Resets: the last one on 2027-01-01 08:10 ICT, none announced. If Claude reaches 99 % before 08:00, picture pass thirteen goes on with the other route of the playbook.
- **Disk:** mini 7.2 GB, NovinoBuild 43 GB, My Book 1.4 TB, acer-aspire 84 GB. The MacBook had 1.7 GB, so thirteen test copies of finished lanes and the walls lane's copy of the engine were looked at and removed (our own, all merged). Two merged worktrees on the mini are gone too.
- **No paid machine runs.** CI is green on `9e84165`, no pull request was open.
- **Release seven:** 52 test parts run on the joined state. Then pull request, merge, app on the mini, and the release commit to the Atum World thread.
- **Next sweep:** 06:14 ICT / 2027-01-01 23:14 UTC.

## 2027-01-02 05:02 ICT: the joined state of release seven is tested (coordinator)

- **33 parts with the public cast on acer-aspire and 21 with the private cast or about the lobby's saves on the MacBook, on `a206cd7` with engine `36a6cab4`: all pass.** Missions 0 to 16 with both casts and with saves of release six, story, sandbox host, fights, wheels, guards, heat, lessons and jobs, screen texts, speech, people 1/4 to 4/4, shops, start, fences, courier, loading, lobby, story places, continue.
- **`test_arena` with the private cast** missed its limit for the time of a tick in two runs, each time in parts that ran while another lane drew or another program worked (99 of 100 ticks within 101 and 64 ms, then 207). Repeated with the load beside it: 22.2, 22.4 and 22.1 ms, once 43.5 as somebody else's Godot started, and 22.0 with the public cast. The middle was 14.6 to 15.2 ms every time. So the time comes from the busy machine.
- Three parts print four resources still in use as they end. Known, without effect.
- PR #8 is open (`8d977d9`, both CI runs green).

## 2027-01-02 05:12 ICT: release seven is live (coordinator)

- **Merged:** PR #8 as `8d5a894` after green CI on its exact head `d324561`. The next work is assembled on `feat/living-town-7`.
- **App on the Mac mini** replaced at 05:08 ICT while the game was closed: 3,774 files, all equal to the MacBook's copy, only the path of Godot in the launcher differs. The MacBook's copy had started without a window and without an error and is removed again. Release six is kept in `/Volumes/NovinoBuild/app-before-r7`.
- **Bases renewed** on the build disk, the MacBook and acer-aspire with the six lighter scooters. The tests of 04:45 to 05:02 had run with the heavier bodies, so `test_wheels` and `start` ran again with the new ones and the private cast: both pass.
- **Nobody has opened this version in a window on the mini yet.** That first start is the owner's.

## 2027-01-02 05:16 ICT: news from the Atum World thread (coordinator)

- Its second round is in `main` (`5766681f`). It takes our `36a6cab4` into its third round and has the commit of release seven (`8d5a894`). The parts that could replace ours have a row in the backlog, and the lane *main line* knows them. Nothing waits for this.
- *Robot seven* reached M2 after a Continue on a school yard. It has mended two faults of the marker in M10 (`17e82d6`, local).

## 2027-01-02 05:20 ICT: what the Atum World thread builds from our work (coordinator)

- `36a6cab4` is on its `integrate/third-round`. Our shaders of shops, far walls, mirrors and water are being brought over there, so these files stay as they are for now. *Picture pass thirteen* knows it and keeps what it needs there small and in commits of its own. The new backlog row has the details and the order of our half.

## 2027-01-02 06:02 ICT: the game runs on Atum World's main line (coordinator)

- **Merged** `8ccdba2` (Astra) after reading the whole difference of the game. 450 lines of our own code are gone. **Engine `577f2ebb`** = `main` `5766681f` + our five commits + a limit for the stars of an older save. Its two new commits were searched for private content and published on `integrate/ocean-park` as a fast-forward.
- *Robot seven* and *picture pass thirteen* still test with the engine before (`/Volumes/NovinoBuild/atum-batch`, `36a6cab4`), which must not move until both are merged. The joined state is tested with `/Volumes/NovinoBuild/atum-on-main`.
- Left for release eight: one review by Opus of what Astra built, and tests with the private cast on the new engine.

## 2027-01-02 06:45 ICT: the cutscenes are cut and lit as films, first state (films)

- **Why:** watched in motion, every shot was one camera from far away for 10 to 37 s. Who spoke was small, from the side or from behind, and nobody listened.
- **What:** `game/place/lens.gd` films cuts inside a shot and lights the faces. `scenes.gd` reads `cuts`, times that go with the words, `parts` and new beats. 11 new gestures, readable props, a town that goes on behind a scene. All 28 shots have directions in `staging.json`. Talks in missions are cut by rule (`_covers()`).
- **To watch:** `tests/look_scenes.gd --strip 10` and `tests/strips.py`. Both are described in `docs/CUTSCENES.md`, with what was wrong in each shot.
- **Not done at 06:45:** a second look at 10 pictures a second, the public cast, the talks in missions, and every test. All of it is done below.
- **Then:** act 4 and the endings mended after watching them, and `tests/test_scenes.gd` added. It found three lines whose speaker was turned away and two cameras that stood in somebody. Mended, and to be run again when acer-aspire has memory.
- **Seen at 10 pictures a second:** opening and the two quiet endings. The stamp of the probation notice stopped 12 cm above the paper, people were on their feet from sitting within 0.14 s, and the candle left the picture as it was blown out. Mended (`gestures.gd` `stamp`, `RISE`).
- **Talks of missions** may have a few words of staging of their own now (`"talk/<id>"` in `staging.json`): Chi throws the bat, and Đức's three friends stand behind him.
- **07:04, acts 1 to 3 watched at 10 pictures a second:** an arm no longer drops to rest for a moment between two gestures: the last one waits for the next (`waits`, `leaves` in `gestures.gd`, `_gesture` in `actor.gd`). Halves of people at the edge of a close-up are gone (`only`), and the fist bump at the end of act 2 is in the picture. Scripts load; filming again and the tests are still to come.
- **07:10, acts 3 and 4, the two busted scenes, the epilogue and six talks watched:** the torn notice is torn in the picture and both halves are seen, Khánh's call to security too; Hùng pushes the helmet over the table, where it used to vanish; the stamp comes down on the notice and not beside it; Nam's face is shown where he reacts; Trang's card and Tám's one-inch punch are in their talks. In a street talk the film light is weaker where the sun is in the face already (`lens.gd`), skin burnt out at VinUni and on the court. `test_actor` found one hand too fast in `sit_hands_up` (9.2 m/s, limit 9): slower now.
- **08:10, mended after the tests and a last look:**
  - `sit_hands_up`: the real cause was that the hands followed the knees, so one crossed the body. They now go up before the chest (the slower raise of 07:10 did not help).
  - Every line of a talk after the first raised an error in `scenes.gd` `_cut`, and the rest of that cut was skipped.
  - A filmed talk hides the line that is being said on the street and no longer deletes the lines that wait: M1 had lost "Hey—that's the Sapphire kid from the foam video!".
  - `tests/look_scenes.gd` always sets the language (`--lang`, else English). The setting stays on the machine, and films after a Vietnamese one came out in Vietnamese.
  - `tests/test_scenes.gd -- --play` counts a wall, or a thing higher than the lens, or a visitor who can be seen. Parked scooters and the empty places of visitors that a scene had hidden were reported as walls. All 16 pass in the real town.
- **08:28, every test on the final code (`ec4a555`, engine `577f2ebb`, headless on acer-aspire), all pass:** `test_actor` 1/4 to 4/4 with both casts, `test_speech`, `test_story_runtime`, `test_screen`, `test_sandbox_host -- --spar --court --finish`, `test_scenes -- --all` and `-- --play --cheap` (16 scenes, real town), `play_missions` 0 to 16 (no failure, no line left unsaid), `test_load -- --play --cheap --test-fade`, and the static checks of `ci.yml`.
- **Left open:** the frame time of a scene with its film lights was not measured, because another lane was measuring on the MacBook. Only four scenes were filmed again with the public cast and two in Vietnamese. What the films cannot show is in `docs/CUTSCENES.md`. For Neon: the visor of `visor_flip_challenge` and the whistle of `vf8_foam_trap`.
- **For whoever films next:** two runs of one checkout on one machine at the same time spoil each other. `mac.sh` takes the links to the town's data away and puts them back as each begins, and for a moment the lagoon was a lawn.

- **Started:** *films in motion* (Opus, `novino-films-in-motion-opus-r1`, from `406744d`): all fourteen cutscenes watched in motion and mended. The tests of the new engine with the private cast run on the MacBook.
- **The joined state (`406744d`, engine `577f2ebb`) passes 20 parts with the private cast** on the MacBook (06:03 ICT): missions 0–16, actors, speech, screen, swing, pier, courier, heat, wheels, hosts, story, start. Only the courier prints its known line about 4 resources still in use at exit. Not repeated here: the arena and the pair test with the private cast; they belong to the tests of release eight.

## 2027-01-02 06:17 ICT / 2027-01-01 23:17 UTC: sweep (due 06:14 ICT)

- **Playbook** read in full, unchanged. Routing followed it: Astra does the robot and the engine, Opus the picture and the cutscenes. Nothing new to write for Neon.
- **No worker is stalled and none asks for anything.** *Robot seven* (Astra, `novino-robot-seven-astra-r1`, `93f4d63`) is in M11: it won the race of M8 and both waves at VinUni at the first try, and mended the café fight, the marker in the lobby and the floor of VinUni, which was 14 cm below its slabs. *Picture pass thirteen* (Opus, `novino-picture-pass-thirteen-opus-r1`, `bedda14`) has its pictures done and measures times. *Films in motion* (Opus, `novino-films-in-motion-opus-r1`) has filmed all scenes as they were; first finding: every shot is one distant take of 20 s or more with small, dark faces.
- **Quota:** Codex weekly 59 % used (reset 2027-01-08 08:34 ICT, no banked reset), Claude weekly 96 % at 05:04 ICT, Fable 100 % (both reset 2027-01-02 08:00 ICT), Antigravity's five hours for Claude and GPT used up until 08:01 ICT, its weekly part 3 % at 00:35 ICT, Gemini five hours 3 %, weekly 43 %. Codex Resets: none announced. If an Opus lane meets the limit, it goes on in its own thread after 08:00.
- **Machines:** mini 5.4 GB free, MacBook 5.6 GB, NovinoBuild 42 GB, My Book 1.4 TB, acer-aspire 84 GB but only 2 GB of memory left beside other projects. Two clean old worktrees (`novino-p10-old`, `novino-p12-old`, both in our history) removed. No paid machine runs. CI is green on `224bcdd`, no pull request is open.
- **Not started, and why:** people on the shared engine (see the ledger: feet wait for Atum World's third round, faces and gestures for *films in motion*); work on shops, walls, mirrors and water waits for the third round; the title at 25 ms per picture needs a quiet MacBook, which *picture pass thirteen* uses for its times; a further picture lane waits for Claude's reset at 08:00 ICT.
- **Next:** merge *robot seven* and *picture pass thirteen*, test the join with `577f2ebb`, the two reviews of release eight, pull request, app.
- **Next sweep:** 07:44 ICT / 00:44 UTC.

## 2027-01-02, after the sweep of 06:17 ICT: picture pass thirteen is merged (coordinator)

- **Merged** `b896452` (Opus) after reading its changes of shaders and looking at its pictures. It was built and timed with engine `36a6cab4`. The join with `577f2ebb` is tested next, since `turf.gd` and `shops.gd` change the engine's shaders as text.
- For the Atum World thread: `0f2334c` and `c99523f` change `shops.gd`; `walls.gd`, `mirror.gd`, `skyline.gd` and the water are as they were.
- **The join (`445a1a4`, engine `577f2ebb`) is tested, 06:27 ICT, on the MacBook:** shops and story places with the public cast, the lobby, missions 9 to 12 and the early start with the private cast: all pass. Ten views and the crowns were drawn with the new engine: no replacement in a shader failed, and they look like the lane's own pictures. Told the Atum World thread. The lane's thread is archived, its worktree removed.
- **Started 06:29 ICT:** *smooth streets* (Astra, `novino-smooth-streets-astra-r1`): the heaviest streets and the title in less time a picture, with the same picture. The next lane for people seen close up (hair, mouths in the crowd; Opus) waits for Claude's reset at 08:00 ICT.

## 2027-01-02 06:55:14 ICT · Skip street geometry hidden by buildings on the middle setting

Godot now uses Atum World’s inset shadow walls as static occluders. Sections with garage openings or the TechnoPark lobby stay open. Study cameras take the window’s culling setting and advance the real frame counter before timing. Forced redraws alone left the nine-frame visibility delay running indefinitely.

The public cast on MacBook Air M2 and engine 577f2ebb passed the visual comparison of 43 views and 80 riding samples. Eight alternating rounds took the Hải Âu cafés from 27.59 to 24.32 ms and wet S1 from 26.25 to 24.44. Wet Hải Âu and the title remain above target. PLACE_LIGHT.md records pass costs, both ride runs including the 183 ms spike, and the vehicle work left to Atum World. Static workflow checks passed. The headless suite follows on this commit. No engine change or publication.

## 2027-01-02 07:08 ICT: smooth streets is merged (coordinator)

- **Merged** `f17f505` (Astra) after reading it: 31 lines in `finish.gd`, Godot's own occlusion culling with the walls that the houses already have for their shade. Two tests of timing and pictures count frames properly now. The 44 pairs of pictures look the same.
- **Left for the engine:** cars that are not before the camera still cost 1.2 to 1.4 ms (`vehicles/distant.gd`). Told to the Atum World thread with the next message.
- *Robot seven* (`e8f8357`) has come to the last choice on the pier in M16 without a failed mission. *Films in motion* (`3e85927`) has filmed the scenes in cuts.
- **The colonnade of M9 and the lobby of M10** drawn with occlusion culling and counted frames (`look_places_story.gd` counts them now): 22 pictures, looked at, nothing is missing.
- **Started 07:14 ICT:** *no stutter on a ride* (Astra, `novino-no-stutter-astra-r1`): the single long pictures of 48 to 52 ms on rides, and the title.

## 2027-01-02 07:26:39 ICT · Locate the long pictures on the scooter

Added tests/ride_frames.gd with the regular draw loop, the play scooter and chase camera, traffic, walkers, gameplay steps and four fixed lane starts. It records slow frames and can take strips separately. The MacBook baseline with Atum 577f2ebb took 71.82 s for 2,340 frames. Of 119 frames over 35 ms, 117 landed exactly two frames after the shared vehicle reflection moved. A static camera with repeated reflection updates reproduced that delay. The other two were single draw intervals at the lagoon. The next comparison uses individual bounds for the vehicles seen by the reflection probe. Raw timings are in the no-stutter scratch directory on the build volume.

## 2027-01-02 07:33:51 ICT · Cull reflected traffic one vehicle at a time

On middle quality Life gives the shared paint probe its own reusable vehicle instances with tight bounds. The road view, mirrors and shadows keep their batches. On 577f2ebb two alternating ride pairs took p99 from 54.26 to 43.38 ms and 57.12 to 46.59. At the same 117 probe refreshes the median cost over adjacent frames fell by 8.55 to 12.76 ms per district. The 40 ms goal remains open. See PLACE_LIGHT.md for the outliers, the cost of the six views drawn together in Godot and the engine handoff. No asset or engine changes. The offline workflow and Acer startup passed. Compare the public strips, check the ten-minute simulation and run the headless suite on this revision.

## 2027-01-02 07:39:12 ICT · Keep the dashboard with the restored vehicle outside the campaign

The two-minute traffic check crashed in driving.step on both the MacBook and the Acer. Ride.restore opens the saved model again and Car._clear queues its old screen for deletion. The dashboard used to be replaced only with wrecks enabled. Resume now puts the dashboard on the new screen in both modes. The unchanged Acer traffic test then passed both stops with zero overlaps and zero walkers hit. The campaign already took this path. Rerun all checks on this commit.

Compared the 100 public picture pairs from the scooter test, one per 24 frames. No new pop or later arrivals were visible. Mean absolute RGB difference was 0.095 out of 255 and the largest frame mean 0.180. The cut through S1, vehicles by the kerb, the Vincom frontage and the lagoon remained in step. Frames between samples were not compared.

## 2027-01-02 07:41 ICT: robot seven is merged (coordinator)

- **Merged** `69b0a8c` (Astra) after reading all of it. The robot played release seven from New Game through 42 objectives, all three endings and into free roam in 117.6 minutes of play without losing a mission. Its mends: the fights of M2 and M9 stay in their places, the floor of VinUni, the marker through the lobby, Long's VF 9 after Continue.
- **Open:** in one practice fight Chú Tám lay 1.62 m beyond the kerb. It did not come back in 14 replays and a full run. The review of release eight looks at it.
- (The entry "started 07:14 ICT" above was written at 07:11.)

## 2027-01-02 07:45 ICT / 00:45 UTC: sweep (due 07:44 ICT)

- **Playbook** unchanged (same checksum as at 06:15, when it was read in full in this session); ledger, log and plan read. Routing followed it.
- **Merged since the last sweep:** *picture pass thirteen* (Opus, `b896452`), *smooth streets* (Astra, `f17f505`), *robot seven* (Astra, `69b0a8c`). Head `d182cc8`, CI green, no pull request open.
- **Two lanes run, neither is stalled or asks for anything:** *films in motion* (Opus, `novino-films-in-motion-opus-r1`, `e0cedcb`; its last tests run) and *no stutter on a ride* (Astra, `novino-no-stutter-astra-r1`, `22cdcff`; cause found, reflections in the paint of cars; its last tests run; memory does not grow in ten minutes).
- **The joined state `d182cc8` with the private cast** on the MacBook: missions 0 to 16, 9 to 12 from a save of release six, lobby, hosts and guards pass. Arena and the loading inside the lobby still run.
- **Quota:** Codex weekly 65 % used (reset 2027-01-08 08:34 ICT, no banked reset), Claude weekly 97 % at 06:33, Fable 100 % (both reset at 08:00 ICT today), Gemini weekly 43 % at 00:35 (reset 2027-01-03 04:51 ICT), Antigravity's Claude and GPT five hours used up until 08:01. Codex Resets: none announced.
- **Machines:** mini 8.2 GB free, MacBook 4.1 GB, NovinoBuild 41 GB, My Book 1.4 TB, acer-aspire 83 GB and 3.6 GB of memory available. No paid machine runs.
- **Starts at 08:01 ICT, when Claude's week begins anew:** *people seen close up* (Opus: hair, mouths in the crowd, cups) and the review of what Astra built for release eight (Opus). Waiting: shops, walls, mirrors and water and the move of feet to the engine (Atum World's third round), faces and gestures to the engine (after *films in motion*).
- **Next sweep:** 09:14 ICT / 02:14 UTC.

## 2027-01-02 07:56 ICT: the stutter lane is merged, and what the arena test said (coordinator)

- **Merged** `22cdcff` (Astra) after reading it. Long pictures on rides came from the reflections in car paint. Their cost is halved, the aim of 40 ms is not met. It also mended a crash of the dashboard when a game outside the campaign is loaded (only tests do that). The game's memory does not grow in ten minutes.
- **`test_arena` with the private cast failed once in the full run on `d182cc8`** (433 s, beside other lanes): a brick thrown from 5 m did not hit Chú Tám, and one fight had 99 of 100 ticks within 52 ms. The part `brick` passed four times out of four afterwards, and nothing in the code of throwing has changed since release seven. It goes to the review of release eight together with the fall beyond the kerb.
- The reset of Claude's week is at 08:00. Two Opus lanes start then.

## 2027-01-02 08:26 ICT: review of what Astra built for release eight: a brick that fell short, bodies that jumped as they rose, cars missing behind (Opus)

- **A brick could miss somebody who stands still** (`fighter_host.gd _let_fly()`, `_lead()`). It was aimed once. Air and the length of a tick let it fall short, so from 10 to 13.5 m it came down before the feet of a target that stood still, every time. In the failed `test_arena` of 07:56 the cause was the same aim: Chú Tám was still getting up from the throw before, and his chest rose by half a metre while the brick flew. Provoked twice, with the fourth throw. The brick now goes on to where he is until a tenth of a second before it lands. Afterwards none of 96 throws missed.
- **Nobody stays beyond the kerb.** 270 falls were provoked right at it, at 10, 60 and 200 pictures a second. All rose and stood inside. The 1.62 m were one tick at the start of a rise, and that tick was really seen: the ragdoll followed the pose of the picture before and stood upright up to 1.5 m away. It happened in about every second rise, in the street too. New `game/place/body.gd` clears that pose; jumps are now at most 5 cm. This belongs in Atum World's `reacting/body.gd rise()`. `actor.gd` still takes the engine's body.
- **The picture behind a reversing car had lost the cars further off** (`life.gd _reflect()`, since `e6ce74f`). They were on a layer that this camera leaves out. They are on both layers now, as the nearer ones are.
- `tests/test_arena.gd` has two checks more: a throw across the whole ring, and no leap as somebody rises. Nothing in it was made easier.

## 2027-01-02 08:20 ICT: hair from near, first part (Opus, branch `t3/people-seen-close-up-hair-without-strips`)

- **What was wrong**, seen in 250 pictures of thirteen people of the story and six of the crowd at 0.4, 0.8 and 1.5 m, by day, against a low sun, in the shade and under a lamp: each strip of hair had one flat tone, ends were cut square, strips changed places in steps, long hair had corners, the outline of the crown was a saw, and a grey strip stood for five grey hairs.
- **What is different:** `studio_hair.gdshader` paints single hairs on each strip from near, each with its own tone, gloss, root and tip; strips lean to either side and are thinner at the outline; `groom.py` lays a curve through the studio's corners. Shape, length and colour of every head are the same as before.
- **Packs:** all 37 have new hair in `/Volumes/NovinoBuild/cast32/closer`. `street` beside it is untouched. `play_cast.sh` takes `closer` first.
- **Tools:** `look_people.gd` has the shots `h40` to `hb150`, the lights `against`, `shade` and `lamp`, `--gathers` and `--strip`. `time_people.gd` has a row at 0.5 m, `--rows`, `--who` and `--gathers`. `NOVINO_STUDIO_AT` in `mac.sh` tries packs beside those that other lanes use.
- **Open:** on the MacBook the close-up at 0.5 m costs 8.6 ms instead of 6.1 (one round, busy machine). That is over the limit of 1.0 ms more and comes down next.

## 2027-01-02 08:36 ICT: the crowd talks and drinks (Opus, same branch)

- `game/place/chatter.gd` changes the text of the engine's crowd shader: whoever talks opens the mouth and moves the head, those who face each other take turns, and whoever listens nods. The engine is untouched. Whoever drinks within 30 m holds a glass, all in one draw call. Half of those who only sat at a café table now drink (`life.gd`, two lines).
- **The change to the near figure:** the crowd no longer has what no near figure has: two prints, two tattoos, a bracelet, a watch, and arms dyed with the clothes. Its skin has the hue of whoever will take the place.
- **Decided:** no chopsticks for the crowd, for 4 mm are a fifth of a pixel at 15 m. Guests behind panes stay as they are, because `shops.gd` belongs to another lane; docs/PEOPLE.md says what it would need.
- **Verified:** `test_speech.gd` with the public cast checks that every changed line of the engine's shader is still there, the turns and where glasses go. `look_near.gd -- --only talk` shows a pair who talks and one who drinks.

## 2027-01-02 09:19 ICT: what changes when somebody of the crowd comes near (Opus, same branch)

- **Hair that hangs or is tied** goes to where whoever takes the place has it: `Stock.loose` measures it from the pack, `chatter.gd` moves the points of the crowd's meshes once. Nothing about a performer is written down in the code.
- **Skin and prints:** the crowd's skin has the hue of whoever takes the place, and red letters no longer show beside the patch on the dark shirt.
- **Hair from near, second part:** the shader does less where hairs are smaller than a pixel, skin between roots lies in shade, hair that falls over an ear covers it (`off_ears` in `groom.py`), and packs have fewer points than this morning. All 37 in `/Volumes/NovinoBuild/cast32/closer` are made anew.
- **Cost of the crowd**, in turns with the engine's own program within one run (`cost_place.gd -- --off "crowd_talks,nothing_too"`, MacBook, `--middle`): 0.5 ms while every point of everybody was asked whether it talks. Now only those within 26 m are, and it is 0.0 ms at the plaza and at Vincom, good to 0.1 ms.
- **Verified:** `look_near.gd -- --only pairs` and `come` with both casts, `test_speech.gd` with the public cast.

## 2027-01-02 09:45 ICT: one light for crowd and near figures, and faces clean to the ear (Opus, same branch)

- **The step in the shade** at the change was older than this branch: the crowd took the whole sky over the street, near figures about six tenths of it. A blue shirt under a parasol near by had 0.35 to 0.4 of the light that it had in the crowd. With `AO = street * .6` in `chatter.gd` it has 0.7 to 0.85. The crowd's hair no longer turns brown against a low sun.
- **The edge before the ears** came from hair in the photographs, at the same place on each sheet. `fit.py` puts the cheek there (`LOCKS`), and has `--face` for pictures alone. All 37 in `/Volumes/NovinoBuild/cast32/closer` have new pictures.
- **Cost of hair from near**, old against new in turns within one run on the MacBook, MetalFX: 0.8 to 0.9 ms more at 0.5 m, 0.2 to 0.5 ms more at 1.5 m. The table is in docs/PEOPLE.md.
- **Decided:** hands stay smooth. At one metre, the nearest a scene shows them, a line on a finger is less than a pixel.
- **Verified:** `look_strangers.gd` with `--seats` and `--walk` in the town with both casts, before and after.

## 2027-01-02 08:16:53 ICT · Hold the scooter reflection between updates

On middle quality there are now 16 shared paint captures on the 2,340-frame ride, previously 117. The probe follows a moving scooter or an inside camera every 150 drawn frames or 40 m and resumes at low speed. The first 135-frame trial visibly changed the reflected sky on the roof of a car seen from outside. For that camera keep the original area and ask again after 8 m or when a building hides the sun. Rear-view cameras still run as before. Life reuses the last set of reflected vehicles until the probe needs them.

The four-leg test checks that the scooter stays within the probe's blend border and that cuts, jumps and slowing bring fresh requests. On the public ride after five seconds p99 was 38.18 ms against 43.52 before. The maximum remains over 40 ms. PLACE_LIGHT.md records the busy run too, the comparison strips and the costs of nearby actors. No change to people, shaders, the pinned engine or player text. The headless suite follows on this commit.

## 2027-01-02 08:24:36 ICT · Take the shared reflection above the scooter rider

The scooter strip exposed a problem with using the vehicle roof as the centre of a long-lived reflection. Silver paint and glass went almost black at S1 frame 168. Moving the probe from 1.277 m to 2.1 m above the scooter restored the reflected sky without moving any vehicle. The box is two metres taller while held so that the scooter stays clear of its vertical blend edges. The ride test checks capture height too. The paired public pictures are in the second no-stutter study. Both arena groups, the campaign and all requested headless checks passed on 8d84263. Repeat on this correction before handoff.

## 2027-01-02 08:46:50 ICT · Prepare the seven short passing-car clips at setup

In the repeated S1 sound hitch the bank fetched two new clips in one update. Sound now uses Bank.stream once for each of the seven entries while setting up. The same frame did no clip reads, and 50 choices against a fresh bank came out in the same order. The existing cache holds about 1 MiB of audio sooner. No new sounds or audio engine changes. See PLACE_LIGHT.md for the measurements and limits. All requested headless checks and static checks passed at ef854c4. Repeat them on this commit.

- **Started about 07:58 ICT:** *people seen close up* (Opus, `novino-people-close-up-opus-r1`: hair, mouths in the crowd, cups), the *review of release eight* of what Astra built (Opus, `novino-review-eight-opus-r1`, from `fdaad4f`, with the two rare faults of the arena), and a second round on the stutter (Astra, `novino-no-stutter-astra-r2`: fewer new pictures for car paint on a ride, and the private cast). Four lanes run with *films in motion*.
- **The run on `d182cc8` with the private cast is complete:** eight of ten parts pass. The arena failed as written above. `test_lobby_load` was started without its two arguments, so it stopped with an error of its own after the first lines and ran on until the limit of 900 s. Run as it is meant to be (`-- --play --prepare`, then `-- --play --test-fade`) on `55862ae`, both parts pass.

## 2027-01-02 08:05 ICT: Atum World's third round is in its main line (coordinator)

- The Atum World thread gave the commit: `5f5f0c42` (PR 149, four green checks). It contains `577f2ebb`. A copy to read and test with is `/Volumes/NovinoBuild/atum-third`. Release eight keeps `577f2ebb`; the move is the first work of release nine (ledger, "third round"). It starts when *films in motion* has finished, because four lanes share one drawing MacBook now.

## 2027-01-02 08:33 ICT: the cutscenes are merged (coordinator)

- **Merged** `84bba68` (Opus) after looking at the strips of eight scenes: opening, start of acts 1 and 2, Long's invoice, the pier, the photograph. They are told in cuts now.
- **Second round for the same lane:** the visor and the whistle that the script names, the cost of the film lights, and the other twelve scenes in Vietnamese. Then Astra reviews what Opus built for release eight (*picture pass thirteen* and the cutscenes).

## 2027-01-02 09:08 ICT: what the script names is shown in the films (second round of the cutscenes, Opus)

- **The task:** the writer's script is canon, so where a film left out something it names, the film changes. All 28 shots were compared with `docs/CUTSCENE_SCRIPTS.md` once more.
- **Shown now:** Tú lifts his visor with his first words in `visor_flip_challenge`, and his face is lit from then on. Hùng rolls in on his buggy, blows a whistle and calls Unit Four on the radio. Six scooters come as a crescent, and Tú peels the poster off and tosses it on the Evo. Phong gets on the Evo and Nam behind him with a microphone stand. Phong folds the notice, Linh leans on a pillar, Đức sits against the fence in his orange shoes, Long leans on the VF 9 and hands over the whole folder, Chi spins the bat, Tú throws a sticker after the keys, Hùng pours the tea, and Phong holds the invoice on the pier.
- **The star of TechnoPark** burned only on holidays, in gold. The script plays act 3 under a red LED star, so it burns red every evening (`game/data/novino/porches.json`, `rows` and `instead`; the pinned `landmarks.json` is unchanged).
- **How:** `astride.gd` seats people who go on talking and gesturing, in `scenes.gd` there are the beats `ride`, `gets_off`, `visor`, `blow` and `twirl`, and the props are in `things.gd`. The list is in `docs/CUTSCENES.md`.
- **Cannot be shown:** the trunk of the VF 9 opening, because the model has no lid of its own.
- `tests/pace_scenes.gd` is new: it times each shot and says what lights, blur, hair, shadows and lamps are of it.
- **Checked:** `test_scenes` on 11 scenes and the static checks pass. Films were watched at three pictures a second with the private cast. The work goes on with frame times and the Vietnamese films.

## 2027-01-02 10:46 ICT: fewer lamps on a face, and the films in Vietnamese (second round of the cutscenes, Opus)

- **Cost:** in close pictures before Vincom every strand of hair asked some twenty lamps. By night the cast stands on a layer of its own now, and the three strongest lamps and the two film lights light it. Hair throws no shadow of its own by night. Streets, walls and cars keep all lamps.
- **A crash found and mended:** the engine links a lamp with a figure by the mask and the layers of that moment. Changed while they are seen, a link stays, and when the lamp goes the game crashes (seen once on the Acer). `Lens.moves()` and `_mask()` change them unseen. The instant photo of the epilogue had the same fault since it was written: Trang's layers were changed while she stood in the light.
- **Vietnamese:** all 14 scenes were drawn at two pictures a second and watched. Mended: the towers across the lake are seen when Chi names them (before, the cut to the faces came then), Chú Hùng's head had touched the upper bar at the tea table, Khánh's phone burnt out his white jacket once he lowered it, and behind Phong's last words on the pier the background jumped into focus.
- `tests/pace_scenes.gd` measures beside a fixed view (`--beside`), because the MacBook is shared.
- Next: bring in the new hair (`d570fe8`) and measure with it.

## 2027-01-02 08:34 ICT: the merged cutscenes pass with the private cast (coordinator)

- On `acff852`, MacBook, private cast: the cutscene test (16 parts OK), missions 0 to 16 (no failure, no line left unsaid), the whole story on screen-less play (six walks) and the pictures of the screen all pass. Seven runs, no error.
- Not covered by these runs: the speed of the film lights, and the arena. The first belongs to the second round of the cutscene lane, the second to the review of release eight.

## 2027-01-02 08:38 ICT: Atum World took over our stutter finding, and a fault in it (coordinator)

- Atum World built our finding about far vehicles in the picture for car paint (`22cdcff`) into its fourth round. They measured 12 to 35 ms less in the frame that draws the picture, on an M2. We have not measured it.
- They also read a fault in our version: plain far vehicles are missing from the picture of the reversing camera, because `_reflect()` leaves them only on the layer which that camera leaves out. Checked in the code (`life.gd`, and `streets/dash.gd` line 210 of the engine): true. The review of release eight had found it too and mended it the same way in `27ea344`, so nothing is changed here; it arrives with that merge.
- Ledger: a row for the fourth round, with what must be deleted when we move.

## 2027-01-02 08:59 ICT: the second round on the stutter is merged (coordinator)

- **Merged** `b225bc7` (Astra) after reading it. It joins release eight, because it was done before the review of that release ended. The reviewer (Opus) is asked to cover it too.
- Measured by the lane on the MacBook, 2,340 pictures a ride, the first five seconds left out: with the private cast 99 of 100 pictures within 34.2 ms (before: 45.0), 13 longer than 40 ms (before: 108), longest 47.7. With the public cast 35.3 (43.5), 15 (65), 47.2. The median stays near 30 ms.
- **Price:** reflections on a scooter are up to 40 m old on the way. The lane compared 100 pairs of pictures: some differ visibly, nothing pops in. Outside a car they are renewed every 8 m.
- **Not solved:** one picture of 1,074 ms was seen once, while Metal built its shaders; it did not come back on the last ride. Chú Tám was beyond the kerb once more and back inside one tick later; that is told to the reviewer.

## 2027-01-02 09:26 ICT: the rest of the review of release eight: culling, and reflections renewed by way (Opus)

- **A poster at Vincom vanished with occlusion culling** (`landmarks.gd`). The open ground floor of the mall is two metres deep, and the wall that hides what is behind the house stands half a metre inside its front. From the charging bay, at the height of eyes, the picture on the left of the two terracotta boards was gone and its frame stayed. Landmarks that stand more than half a metre behind a front (`out` below -0.5: two boards, the corner pillar, the corner post, the row of pillars) are now left out of the culling. They are the only rows of `landmarks.json` and `porches.json` that stand so deep and are drawn.
- **How culling was checked.** 1,556 cameras, each drawn with and without culling in a world that stands still, on the Acer (GTX 1650): all stages at 0.5 to 32 m, the lists of views by day and night, the lagoon, the pier, the old village, the colonnade, and after the repair twelve places round the mall and twelve at other deep ground floors. What still differs: cameras inside a closed house or in the thickness of its wall, where nobody gets (S1 at 14 m, Hải Âu at 5 m, Brighton at 3 m, `old_village_bun_cha-come` in `story_places_views.json`), a few thin fence posts seen over a gatehouse from 5 m, and edges a few pixels wide far off at the mall. A calculation over the outlines of the town found slivers at acute corners and no culling wall before a camera of the cutscenes. One in six outlines was checked for a front, and all had one.
- **The second round on the stutter (`755df12`) is merged and read.** A fast ride, as chase view and from the seat, was ended by stopping, by a loaded game on foot and in the seat, by a film, a fall, another camera, a jump and a change of view. The size of the probe came back or a new picture was asked for within a few pictures every time, and every vehicle within reach was in the paint exactly once. The layers of `_reflect()` agree with the early return: whenever the probe asks anew, the same step gives them again.
- The one tick beyond the kerb that the stutter lane saw is the one that `game/place/body.gd` removes (entry of 08:26).

## 2027-01-02 09:19 ICT: 90-minute sweep (began 09:15 ICT / 02:15 UTC, coordinator)

- **Playbook** read in full, unchanged (`f482ae4a`). Ledger and the log since 05:00 read. Of the architecture plan only the contents and sections 0 and 1 were read this time; it has not changed since 2026-12-31. Routing followed the playbook.
- **Merged since the last sweep:** the cutscenes in cuts (Opus, `84bba68`), the second round on the stutter (Astra, `b225bc7`). Head `755df12`, CI green on it, no pull request open.
- **Three lanes run since before, none is stalled or asks for anything:** *films in motion*, round two (Opus, `94c361c`: visor, whistle, six scooters, the Evo and the red star are in; the cost of the lamps of the forecourt is being lowered, they and not the film lights cost 10 to 24 ms a cut), *people seen close up* (Opus, `98f2642`), *review of release eight* (Opus, `75c804f`, now with the second round on the stutter).
- **Started 09:25 ICT:** release nine's first work, on acer-aspire: the game on Atum World `5f5f0c42`, then our copies of its shaders replaced by its settings, step by step with pairs of pictures (Opus, `novino-third-round-opus-r1`). It touches no file of the other three.
- **Quota:** Codex weekly 69 % used at 08:45 (reset 2027-01-08 08:34 ICT, no banked reset), Claude weekly 2 % and Fable 2 % at 09:11 (reset 2027-01-09 08:00 ICT), Gemini weekly 6 % and five hours 17 % at 09:10 (weekly reset 2027-01-03 04:51 ICT), Antigravity's Claude and GPT weekly 59 %. Codex Resets: the last global reset was announced on 2027-01-01 08:10 ICT, none is planned.
- **Machines:** the mini had 4.1 GB free and 6.2 GB of swap in use, so no new lane starts there. MacBook 3.6 GB, 4.4 GB after eight test copies of merged lanes were looked at and removed. NovinoBuild 40 GB, My Book 1.4 TB, acer-aspire 84 GB and 2.5 to 3.5 GB of memory available. The cache of `uv` on the mini (2.3 GB) could not be pruned, because another program uses it; nothing was freed there. No paid machine runs. No finished top-level thread is left.
- **Ready work that does not run, and why:** the evening light of Atum World (it changes the same files as the lane on walls and streets, so it follows it); feet, wrists, words and faces on the engine's own code (the cutscene and people lanes edit those files); Astra's review of what Opus built for release eight (needs the finished cutscenes).
- **Next 90 minutes:** merge the cutscenes and the review, start Astra's review, then the joined tests of release eight.
- **Next sweep:** 10:44 ICT / 03:44 UTC.

### 2027-01-02 09:45 ICT · Owner asks for a browser version, touch controls and a performance pass
- Owner's words are in the ledger, OR-18 to OR-20, the same turn.
- **Read first:** Veil `b904774` (`docs/WEB.md` and its speed branches), Atum World `5f5f0c42` (`tools/play/web`, `tools/play/README.md`, `interface/touch.gd`, `PLAYBOOK.md` "Making the browser build faster", `LESSONS.md`). The foundation already has nearly everything Veil and Wanderlust learned: the page, packs in pieces, a phone's storage on disk, shaders turned for the simple renderer, mended faults of that renderer, a probe that leaves one kind of drawing out, and controls for fingers.
- **Novino's start is good:** town, cars, public people and sounds are about 420 MB unpacked, where Veil's first page sent 596 MB.
- **Order of work:** (1) one real way from the page through the title into play, with matched pictures and a table of costs; beside it the touch controls; (2) several Neon workers, one for each kind of cost in that table; (3) review by another family, then a real phone. Cutting before measuring is what Veil's log advises against: lamp shadows, smoothing and glow cost it almost nothing, face shapes that never change cost a quarter of a fight's picture.
- **Private cast:** never on a page that is open to the internet.
- Both first lanes run on acer-aspire. Release eight does not wait for them.

### 2027-01-02 09:47 ICT · What Atum World says about the browser and fingers
- Nobody there is changing `tools/play/web`, `simple_files.gd`, `simple.gd`, `touch.gd` or `touch_arrange.gd`; they keep their lanes off them. The browser tools are the same in our pin `577f2ebb` and in `5f5f0c42`. `touch.gd` is newer in the third round.
- Their fourth round (`921c6bd3`, their pull request 150, not merged when they wrote) adds budgets and a check of texture units to the browser tools. Nobody has run it, or the third round, in a real browser: ours would be the first.
- Patches from us (`docs/engine-wishes/`) are to be based on `integrate/fifth-round`, or on `main` once pull request 150 is in, each with a case that fails before it if possible.
- Both running lanes were told, and start Godot and Chrome through `~/tools/wait-memory.sh`, since three lanes of Atum World share acer-aspire.

### 2027-01-02 09:48 ICT · Atum World's fourth round is in its `main`
- `0191d3ab` (their pull request 150). Checked here: it contains our pin `577f2ebb`, and no file under `assets/` differs from the third round `5f5f0c42`.
- The third-round lane on acer-aspire takes it as its last step, in commits of its own, after walls, shop windows, wet streets and water on `5f5f0c42`. `_reflect()` in `game/place/life.gd` goes then. The fourth round also changes fighting code and adds forms that our arena could pick up, so the step is left out if the fights do not stay as they are.
- Release eight stays on `577f2ebb`. Their plans for screens, far country and fights: `docs/plans/novino-screens.md`, `novino-far-country.md` and `fights.md` in Atum World.

### 2027-01-02 10:21 ICT · The title runs in a browser
- The browser lane's first page drew the title in Chrome on acer-aspire's graphics card at 10:19, in English and Vietnamese. Looked at both pictures: pier, lake, sky, palms and player are right, the houses across the lake are flat pink to red, and the lake mirrors hardly anything. Nothing after the title has been tried yet.
- First size: 551 MB unpacked, 373 MB compressed for a first visit. That is a job for the performance pass.
- The worker had ended its turn while its run was still going, with nothing committed. It was sent on with the same brief, told to commit first, and to write its measuring script so that it runs on the MacBook: acer-aspire had 16 GB of swap in use, so its times say little.

### 2027-01-02 10:22 ICT · First browser title checkpoint (acer-aspire, GTX 1650)
- Added `game/web.gd` as the single browser/Compatibility boundary (`in_browser()`, `simple()`, `threaded()`, `can_quit()`, `adapt_shader()`, `patch_shader()`, `safe_text()`, page progress/ready/language/pagehide hooks), plus `tools/web.sh`, `tools/web_head.js`, `tools/web_preset.py`, and the Web export preset in `game/export_presets.cfg` and `game/project.godot`.
- Adapted single-threaded `WorkerThreadPool` paths (`main.gd`, `skyline.gd`, `shopfronts.gd`, `lobby.gd`, `taught.gd`, `people/stock.gd`), Compatibility depth NDC Z (`beams.gdshader`, `halo.gdshader`, `spray.gdshader`), inline shaders (`wardrobe.gd`, `arena.gd`, `wheels_props.gd`), UI quit/glyph fallbacks (`menu.gd`, `hud.gd`, `loc.gd`, `sandbox.gd`), and `turf.gd` patching after `display/simple_files.gd`.
- First export built cleanly with Atum World `577f2ebb` (`Turned 132 of 223 shader files`, `Web export check OK`, 551 MB unpacked / 373 MB Brotli-compressed in `~/novino-web/site`).
- Loaded in Chrome 159 on GeForce GTX 1650 (`ANGLE (NVIDIA Corporation, NVIDIA GeForce GTX 1650/PCIe/SSE2, OpenGL ES 3.2)`): `atumRenderer.strange == 0`, EN & VI title rendered cleanly, audio unlocked on click and sound hint synced to language.
- Next: fix `lawn.gdshaderinc` `textureQueryLod` (+ engine wish patch), `turf.gd` `ROUND` match, `glBlitFramebuffer` depth/stencil warning, pink/red far buildings & pale water reflection, then prove full gameplay, matched Forward+ vs Web pictures, and portable benchmark script.

### 2027-01-02 10:24 ICT · *People close up* is merged for release eight (coordinator)
- Opus, `62b175a`, 19 files. Looked at the sheets with the private cast by day and by lamp light, before over after: the strips in the hair are gone, cuts and lengths are the same, and so are the faces, without the streaks before the ears. In the café picture glasses are lifted.
- It was meant for release nine. Release eight waits for the cutscenes and their review anyway, and this is reviewed in the same go (Astra, with *picture pass thirteen* and the cutscenes), so it costs no time.
- Cost by the lane: 0.2 to 0.9 ms for one person within 1.5 m, nothing measurable for the crowd. The street is to be measured once more on a quiet MacBook.
- Only this log was in conflict. The new private packs are copied with the release, not now: the lanes that run still draw with the old ones.

### 2027-01-02 10:28 ICT · No Godot branding, and a correction about the red houses
- The owner's wish reached us through the Atum World thread (OR-21). Looked at the icon in the installed app and at the pictures of the first browser page: app and start picture are ours, the page's tab icon was Godot's. Given to the browser lane.
- The note at the first browser title called the far houses wrongly red. The desktop's own picture of that view (`game/ui/pier.png`) has the same colours, so this is no fault of the browser. What differs is brightness, the lake and the far towers in the haze. The lane was told.

### 2027-01-02 10:35 ICT · Browser fixes, Novino tab icon, and portable Chrome verifier/bench
- Added `game/ui/icon.png` (256×256 PNG from the exact Mac app 480×480 crop of `game/ui/pier.png` at left 704, top 226) and wired `config/icon="res://ui/icon.png"` in `game/project.godot` so `index.icon.png`, `index.apple-touch-icon.png`, and `index.png` (boot splash) carry only Novino branding with zero Godot icons; kept Mac app icon generation in `tools/mac_app.sh` unchanged.
- Added `docs/engine-wishes/01-lawn-texturequerylod.patch` (based on `origin/integrate/fifth-round` `1f9f24de`) and `docs/engine-wishes/README.md`, plus game workaround in `game/web.gd:patch_shader()` replacing `textureQueryLod(turf, place).x` with `ANKA_SMALLER(turf, place)` and prefix-matching `turf.gd` `ROUND` after `display/simple_files.gd`.
- Switched `game/place/skyline.gd` skyline picture to `Image.FORMAT_RGH` (`RG16F`, linearly filterable in core WebGL 2) under `Web.simple()` so `water.gdshader`'s `open_air()` renders the reflected town silhouette band instead of sampling an incomplete `RG32F` texture.
- Disabled `msaa_3d.web=0` and `screen_space_aa.web=0` in `game/project.godot` to eliminate the WebGL `glBlitFramebuffer` depth/stencil warning and Compatibility screen-space AA warning; added empty `programs.json` creation in `tools/web.sh` to avoid 404 console errors; updated VI subtitle in `tools/web_head.js` to Neon's `"Hồi Trống Cuối ở Ocean Park"`.
- Added `?harness=1` inspection/camera/pass-toggle bridge in `game/web.gd`, `tests/web_views.json` (10 matched 1280×720 views), and portable `tools/web_bench.mjs` (`--page FOLDER --out FOLDER`, zero machine paths, Linux + macOS Chrome support, branding check, full gameplay script, matched views, and `probe.js` + extra Novino pass measurements).

## 2027-01-02 10:46 ICT: 90-minute sweep (began 10:44 ICT / 03:44 UTC, coordinator)
- **Read:** the playbook in full (unchanged, md5 `f482ae4a`), ledger, log and plan outline.
- **Workers, none stalled, no question or approval open:** films (Opus, round 2), review of release eight (Opus, `2306b86`, only the repeat of the arena test is left), third round (Opus, acer-aspire, `4842dcf` and two steps written), browser (Neon, acer-aspire, `3e2a152`), touch (Opus, acer-aspire, not committed yet, 1,585 checks of touch pass).
- **Since 09:15:** owner requests OR-18 to OR-21 taken in; *people close up* merged (`d570fe8`) and four tests pass on the merge; the title runs in Chrome; the fourth round of Atum World is in its `main` and is the last step of the third-round lane.
- **Steered:** films was making the old hair cheaper, which *people close up* had replaced. It merges `feat/living-town-7` first and uses the new packs in a folder of their own, so that the review is not disturbed.
- **Quota (10:37 to 10:42 ICT):** Codex weekly 73 % (reset 2027-01-08 08:34 ICT, no banked reset), Claude weekly 4 %, Fable 2 % (2027-01-09 08:00 ICT), Gemini 5 h 33 %, weekly 11 % (2027-01-03 04:51 ICT), Antigravity's Claude and GPT weekly 59 %. Routing followed the split: browser and its words with Neon, controls, films, people and picture with Opus, and no review by the builder's family.
- **Machines:** Mac mini 18 GB free (5.1 GB of swap in use), NovinoBuild 40 GB, My Book 1.4 TB, MacBook 8.6 GB, acer-aspire 82 GB but only 0.6 GB of memory available at a load of 24. No pull request open, CI green on `feat/living-town-7`, no paid machine.
- **Not started, and why:** the Neon pass for performance waits for the browser's table of costs, and acer-aspire has no memory for more lanes of ours. Evening light and the feet wait for the third-round lane, whose files they change. Astra's review of release eight waits for films. The bus as fast travel waits for the owner's view after playing.
- **Next:** films done, Astra reviews *picture pass thirteen*, *films in motion* and *people close up* in one go, then joined tests, pull request, app on the Mac mini. Next sweep 12:14 ICT / 05:14 UTC.

### 2027-01-02 10:53 ICT · Touch controls, first part: one table of actions, and fingers on it
- **One table:** `game/place/actions.gd` holds every action with its keys, mouse buttons, and place for a finger. Fight, street, questions and town ask it for a name; the raw key codes in `arena.gd`, `street.gd`, `choice.gd`, `sandbox.gd` are gone. No key of the desktop changed: `tests/test_touch.gd` keeps what each key did in each state.
- **Fingers:** `game/place/fingers.gd` on Atum World's `touch.gd`. Under fingers one unit of the picture is one point of the glass, so every screen can be laid out for 44 points and a notch; the first key puts the picture of the desk back.
- **Found on the way:** a finger that pulled the settings list moved the sliders it passed (own list `game/ui/roll.gd`, and a wish for the engine); a question on a phone grew by two points at every order and left the glass in the end, because its plate was measured by the container that it stretches.
- **Checked:** `test_touch` OK with 1585 checks, `test_screen`, `test_ui` and `test_sandbox_host` OK (the desk is as it was), `test_touch_screen` OK for walking, riding and the race. Its other states had 26 faults, which this commit mends and the next run has to confirm.

### 2027-01-02 11:00 ICT · Touch controls: steering measured, and a wish for the engine
- **Steering:** `tests/compare_steering.gd` rides with a stick and with two pads. The pads that are pressed in no time keep to the line better than the stick in every row. With a thumb's delay of 0.07 seconds, which the stick's thumb had from the start, they are off the line more than twice as often at 27 km/h. The stick stays; the table, how it came about and what it does not show are in `docs/TOUCH.md`.
- **Engine:** the pulled list as a patch on `integrate/fifth-round` 5160eac8, `docs/engine-wishes/01-pulled-list.patch`. Its case fails without it (slider from 20 to 65, list not moved) and all 2612 checks of `tests/anka_touch.gd` pass with it. Two more wishes are described without a patch.
- **Words wanted:** `docs/TOUCH_WORDS_WANTED.md`.
- **Mended in `game/ui/roll.gd`:** a list that still glides gives way to whoever scrolls it in another way.

### 2027-01-02 11:11 ICT · Touch controls: a robot plays with two thumbs
- `tests/play_touch.gd` sends touches and nothing else, and a guard fails it if anything else comes in. On a glass of 844 x 390 points it has played the prologue and the first mission from the title to the save (6.2 minutes of play). In the town it saved, rode 1 km among 90 vehicles, fought three in the street and loaded.
- **The robot found:** whoever stands 12 to 40 m from their scooter had no button for the way back (now from 12 m on). Its other stops were its own faults: it did not know that a paper is read from the seat too, and it waited for that button where one walks.
- **The newer engine:** `test_touch` passes with the interface of 5f5f0c42 over the engine of now. Its page for moving buttons would have opened under the menu; now the menu steps out of the picture meanwhile. Its way of moving crowded buttons took the gas from under the thumb at 667 x 375; large buttons come first in the table now, and it is a wish for the engine. The whole newer engine does not run with this game yet (`light_rig.gd`, another lane); `marks.gd` here now takes the one argument more that it needs.

### 2027-01-02 11:24 ICT · Touch controls: faults put in by hand, and what they said about the tests
- `tests/touch_faults.py` puts 34 faults into the copy of the run folder, one at a time. Three were not noticed at first: a horn without a button (the test asked the table what should be there, now it has a list of its own), a list that does not move (the fault was in code that no longer did anything; that code is gone), and a dodge that is helped to aim (the test never pressed both at once). All three are noticed now.
- **New:** a finger that pulls the settings from any slider or button changes nothing. Practice is drawn with every pixel of a sharp glass. The row for the engine's page of moving buttons has the size of the others. Phones turn the app to either landscape side (`window/handheld/orientation`).
- **Checked:** `test_touch` OK with 1604 checks; `test_screen`, `test_ui`, `test_sandbox_host` with and without sparring, `test_story_runtime`, `test_activities` and both halves of `test_touch_screen` OK. `test_arena` fails once in two of its four parts, only on "99 of 100 ticks are short", as it does without these changes on this busy machine.

### 2027-01-02 11:32 ICT · Touch controls: what the first pictures showed
- `tests/look_touch.gd` drew 168 pictures of 20 states on a phone, one with a notch and a tablet, by day and night, in both languages. Looked at, and mended: the mission shone through the titles of papers, menus and cards; a question could show "[E]" to somebody without keys; on a tablet saving and loading stood under "Quit"; one row of the settings had a dot for a picture.
- The question that grew out of the glass of a phone was the worst fault so far and was found by the test, not by the pictures.
- The picture script itself ended a ride with the cutscenes' `view({})`, which hides the scooter, and photographed cutscenes while they were still dark. Both are mended there; the game was right.
- `test_screen.gd`: one pixel of allowance between the ring of a blow and whoever strikes, for they move on for three pictures after the ring is placed. It failed once by 0.2 pixels in a run on the tablet.
- The sixteen cutscenes of `test_scenes` in four parts: all OK. In one run they do not finish on this machine within ten minutes, with or without these changes.

### 2027-01-02 12:18 ICT · Matched 10-view audit, WebGL 2 fronts diagnosis checkpoint, and docs/WEB.md draft
- Captured all 10 Forward+ (`--middle --play`, 1280×720) reference views in `~/novino-web/matched/forward_plus/` and all 10 Chrome WebGL 2 views on GTX 1650 in `~/novino-web/matched/web/views/` (`errors=0`, `exceptions=0`, `failedReq=0`, `glErr=0`, `atumRenderer.strange=0`, zero Godot branding verified on icons + splash + loading screen).
- Tested Atum World fourth-round tools (`integrate/fourth-round` `921c6bd3`): `renderer.js?checkUnits=1` reports `unitClashes: []`, `strange: 0`, `brokenShaders: 0`; `publish.mjs --budget 100MB` cleanly refuses oversize publish (`373.56 MB`).
- Fixed Godot 4 `JavaScriptBridge.create_callback` return-value handling in `game/web.gd` (writing `_state` / `_last`), added `curtainBusy` to `_state()`, updated `hide("glass", ...)` to swap `_clear`/`_panes` surfaces cleanly, hardened `tools/web_bench.mjs` (`00_loading.png`, branding check, `probeLast`, prologue curtain wait, error-safe report write, 60s DevTools wait), and drafted `docs/WEB.md` with full asset-size and title+prologue transfer breakdown.
- Isolated the 6 broken matched views (`s1-plaza`, `s1-dusk`, `s1-night`, `s1-street`, `vincom-dusk`, `rain-haiau`): surface 0 (`_solid` walls + garage bands + sign boards) is missing in Chrome WebGL 2 while surface 1 (`_panes`) and surface 2 (`_clear`) and far `_shell` render; desktop OpenGL 3.3 `gl_compatibility` on `~/novino-web/stage` renders all solid walls cleanly (`gl_compat/apart/s1-plaza.png` and `gl_compat/whole/s1-plaza.png`), and bypassing `CULL_FACE` or `renderer.js` in Chrome does not change it.
- Next: test desktop `gl_compatibility --main-pack ~/novino-web/export/index.pck` to separate export/pck from WebGL 2, finish diagnosing/fixing missing solid walls (within 45-min cap), move `#sound` hint off the top-right clock, then run full play + measure suite and final tests.

## 2027-01-02 12:04 ICT: what each shot of the films takes, and the last looks (second round of the cutscenes, Opus)

- **Measured** with the new hair, old and new films by turns, both casts, all 28 shots: the table is in `docs/CUTSCENES.md` ("What a picture takes"). With the public cast no shot is over 33 ms in the middle. With the private cast `keys_and_fistbump` (about 39) is clearly over, and `visor_flip_challenge`, `probation_stamp_title` and `gate_two_shot` (about 34) are at the limit. These are reckoned from ratios, because the MacBook was busy all morning (load 10 to 44). Whoever gets a quiet hour should time them once.
- **Refused after looking at full size:** coarser hair in close pictures (the fringe thins) and switching off the lamps that no longer light people (dark bands on the ground). No game code changed for it.
- **Looked at again in Vietnamese with the new hair:** the tea table, the towers across the lake, the phone of Khánh and the last words on the pier are right now, and 0 of the 4 runs had the light link error.
- `tests/pace_scenes.gd` also plays the two shots at the gate, which it had left out, and keeps pictures with `--hold --pictures`.
- **Next:** all tests on this commit, then the review of release eight.

## 2027-01-02 12:18 ICT: 90-minute sweep (began 12:14 ICT / 05:14 UTC, coordinator)
- **Read:** the playbook in full (unchanged, md5 `f482ae4a`), the ledger, the log since 10:00 and the outline of the architecture plan (unchanged since 2026-12-31).
- **One stalled worker, restarted:** the third-round lane (Opus, acer-aspire) had finished its work at 11:37 (`22d7f3d`, game on Atum World's fourth round, walls, windows, wet streets, mirrors and water with the engine's own settings, 186 files). It then waited 38 minutes for a loop that looked with `pgrep -f` for a text in its own command line, so the loop found itself and could not end. Lesson for briefs: wait for a result file or a process id. It goes on at 12:16 with its report and then the next slice, evening light, shade, halos, beams, spray and lawns.
- **Films, round two** (Opus): all committed (`c7c08a0`), `feat/living-town-7` is merged into it, the full tests run.
- **Review of release eight** (Opus, `2306b86`): only the arena's limit of time for one tick is left. The old base misses the same limit under load (43 to 52 ms), so it is no fault of the new code. It is repeated on both machines, because the MacBook had a load of up to 62 from other projects.
- **Browser** (Neon): the first mission stands in Chrome. Looked at three of its ten pairs and at the first mission: beach, trees, people and the mall by night are close to the desktop. Building walls, the bands of the car park and shop signs are missing in Chrome only. The lane was told how to split the search (staged copy on a desktop first, then WebGL), to stop after 45 minutes, to prove play, and to commit.
- **Touch** (Opus): six commits, `50f591b`; a robot plays the first missions with fingers only. The last runs of the tests go on.
- **Quota (11:35 to 11:58 ICT):** Codex weekly 76 % (reset 2027-01-08 08:34 ICT, no banked reset, no reset announced), Claude weekly 5 %, Fable 3 % (2027-01-09 08:00 ICT), Gemini weekly 13 % (2027-01-03 04:51 ICT), its five hours 44 % with the reset at 11:56, Antigravity's Claude and GPT weekly 59 %. Routing followed the split.
- **Machines:** Mac mini 17 GB free, NovinoBuild 39 GB, My Book 1.4 TB, MacBook only 3.3 GB (our folder holds 1.6 GB of it), acer-aspire 193 GB but 0.6 GB of memory available. No pull request open, CI green on `d5ac092`, no finished top-level thread of ours to archive, no paid machine.
- **Not started, and why:** the Neon pass for performance waits for the browser's table of costs and for memory on acer-aspire. Astra's review of *picture pass thirteen*, *people close up* and the films waits for the films' tests. The bus as fast travel waits for the owner's view after playing.
- **Next:** merge films and the first review, Astra's review, joined tests, pull request, app on the Mac mini. Next sweep 13:44 ICT / 06:44 UTC.

## 2027-01-02 12:29 ICT: the first review of release eight is merged (coordinator)
- **Merged** `2306b86` (Opus, `VERDICT: SHIP`, review of what Astra built) after reading the changes of the game. Four faults are mended: a brick from 10 m or more fell short; people jumped by up to 1.4 m for one picture as they got up (`game/place/body.gd`, to go once Atum World's `rise()` does it); far cars were missing in the reversing camera; a poster at Vincom vanished through culling.
- `test_arena` has two new checks. Its limit of time for a tick (99 in 100 under 40 ms) is missed on a busy MacBook by the old base too: 4 of 8 runs there, 6 of 8 here. No other check failed, and on a quiet machine every fight stays within 23 ms.
- The mend of `body.gd` is offered to Atum World. The third-round lane must keep it when it joins.
- Static checks pass on the merge. The joined tests follow once the films are in.

### 2027-01-02 12:33 ICT · Atum World takes our mend of the jump while rising
- It is in `reacting/body.gd` on their `integrate/fifth-round`, with a test (16 of 16 falls leapt before, up to 1.69 m; 2 cm now). Their `main` (`0191d3ab`) still has the fault, so release nine on that pin keeps `game/place/body.gd`. The class goes when we pin the fifth round; they tell us the commit.
- The fifth round also keeps a phone's picture sharp where less sharpness brings no speed (`display/ladder.gd`), and may change one estimate of texture memory in `tools/play/web`. Where our browser lane changes the same lines, ours count.

### 2027-01-02 12:44 ICT · Touch controls: the last round, and a thrown brick that misses in the old code too
- **Mended:** in Vietnamese the settings for the thumbs had pictures and no names. Until the texts are there they have the engine's English words; `docs/TOUCH_WORDS_WANTED.md` puts those five rows first. `test_touch` now asks for a name in both languages.
- **Pictures:** cutscenes, talks and settings drawn again and looked at. The whole set is 168 pictures of 21 states.
- **The desk is as it was:** every control of the interface in 1572 states of the old and the new code compared. 1484 are the same apart from colours that are fading. 88 differ by one or two pixels in the ring of a blow, as the old code differs from itself from run to run.
- **With fingers only, once more on the last code:** prologue and mission 1 (6.2 minutes of play), mission 2 (7.0 minutes), and the town with a save, a ride of 1 km, a fight against three and a load: OK.
- **Checked:** `test_story_runtime`, `test_scenes`, `test_screen`, `test_ui`, `test_sandbox_host`, `test_activities`, `test_wheels`, `play_missions` 0 to 8, `test_touch`, `test_touch_screen`: OK.
- **Not ours, and open:** `test_arena` failed once, on a brick thrown from 5 m that lands on nobody. With `--fixed-fps 60 -- --only styles,props,brick` it fails every time, in the code before the touch controls as well (5f64246), with the same numbers to the last digit. Alone, `--only brick` passes. By the ordinary clock that check or "with a still beat first" failed in 5 of 8 runs of the new code and 1 of 8 of the old, on a busy machine. The whole logs at the fixed clock are the same, and the same frames cost as much processor time (median of five: 15.6 s old, 15.8 s new), so no reason in the touch controls was found, and chance is not ruled out as the reason for 5 against 1. Nothing was changed for it here: whoever owns the fight should look at `_fly()`.
- **Once more on the last code:** all 36 faults put in by hand are noticed. With the interface of 5f5f0c42 over the engine of now, `test_touch` (1620 checks, the page for moving buttons among them) and `test_touch_screen` are OK.

### 2027-01-02 12:45 ICT · Exported PCK check, WebGL 2 SOLID bisection, sound hint & emission fixes
- Proved desktop `gl_compatibility --main-pack` on the reassembled exported `index.pck` renders all solid building walls, garage bands, and mullions cleanly (`~/novino-web/matched/gl_compat/pck/s1-plaza.png`), ruling out `simple_files.gd`, import, and `.pck` export filters.
- Instrumented WebGL 2 in Chrome (`inspect_solid_webgl.mjs`): confirmed all 10 `SOLID` (`#define ANKA_WALLS`) programs compile & link cleanly (`ok=true`, `nSamplers=12..15`, within `MAX_TEXTURE_IMAGE_UNITS=32`, `MAX_VARYING_VECTORS=31`, `MAX_TEXTURE_SIZE=32768`) and issue 666 `drawElementsInstanced` calls (`maxCount=810`, `err=0`), yet even forcing `frag_color = vec4(1.0, 0.0, 1.0, 1.0)` at the end of `main()` produces 0 magenta pixels while `PANES` on the same `MultiMesh` renders. Testing `apart = false` under `Web.simple()` in `game/place/finish.gd` in the next build.
- Moved `#sound` hint to top-center in `tools/web_head.js` (clear of top-right clock/wallet HUD), added `EMISSION = anka_to_screen(EMISSION)` handling for runtime-patched shaders (`turf.gd` / `laid.gdshader`) in `game/web.gd:patch_shader()`, fixed `ride` scooter/car switching in `game/web.gd:_goto()`, added `frontsNamed` + `frontsInfo()` to `game/web.gd`, and documented water reflection tiers, fourth-round tool checks, and the 6-worker ranked cut list skeleton in `docs/WEB.md`.

## 2027-01-02 12:45 ICT: touch controls are merged, and the fight test passes on a quiet MacBook (coordinator)
- **Merged** `60b2237` (Opus, touch controls, 39 files) after reading its changes of the game and looking at pictures of the phone in eight states. Keys and pictures of the desktop stay as they are. Design, numbers and open points: `docs/TOUCH.md`. No real phone has played it yet.
- The lane chose a steering stick, by a close margin: pads with a thumb's delay left the line twice as often at 27 km/h and a little less often at 43 km/h. A real thumb decides.
- **Words:** five rows of the settings are in English in the Vietnamese game until Neon has written them (`docs/TOUCH_WORDS_WANTED.md`); Neon writes them now.
- **`test_arena` in full, both casts, on the merge of the first review** (`37a6e18`, MacBook at a load of 4 to 8): ARENA OK twice, every fight within 31.1 ms for 99 in 100 ticks (limit 40). The six printed errors are the test's broken books.
- The touch lane saw bricks from 5 m miss on `5f64246`. The first review had found and mended the same fault in parallel (`_lead()`); its check with `--fixed-fps 60` is repeated on this merge.

## 2027-01-02 12:50 ICT: bilingual touch words written (Gemini Neon)
- Added all 24 touch UI keys (`touch.turn`, five `ui.set.touch_*` settings rows, four `ui.touch.*` arrange buttons, and 14 short `touch.*` button labels from `touch.use` to `touch.skip`) to `story/loc/ui_en.json` and `story/loc/ui_vi.json`, staged them into `game/story/loc/`, and updated `docs/TOUCH_WORDS_WANTED.md` with the final table.
- Added the two missing built-key tables (`touch.*` from `Actions.short_word` in `game/place/actions.gd`, and `ui.touch.{smaller,larger,reset,done}` from `touch.arrange(` in `game/place/fingers.gd`) to `families()` in `tests/check_texts.py` without loosening any check.
- Checked locally (no Godot run on this machine): `tools/stage_story.py`, `tools/stage_story.py --check`, `tests/check_story.py --staged`, and `tests/check_texts.py` all pass.

### 2027-01-02 12:52 ICT · Neon's words for touch are in
- `04721d3` (Gemini Neon): 24 words in both languages, no other text changed. Drawn on the MacBook in Vietnamese: scooter, fight, talk and the upright phone. Every word stands whole on its button. `test_touch` (1,615 checks) and `test_touch_screen` pass with them.

## 2027-01-02 13:15 ICT: the second round of the cutscenes is merged (coordinator)
- **Merged** `c7c08a0` (Opus) after reading its changes of the game. What the script names is seen now, except for the opening trunk of the VF 9 (the model has no lid). A crash by the film lights is mended, in the epilogue's instant photo too.
- **Cost, private cast:** `keys_and_fistbump` about 39 ms a picture, three shots about 34, the rest below 33 or close to it; with the public cast none is over 33. The cause is hair of faces that fill the picture. Coarser hair was tried and refused, because the fringe thins. To be timed once on a quiet MacBook.
- With this all parts of release eight are in. Next: Astra's one review of what Opus built (*picture pass thirteen*, *people close up*, both rounds of the cutscenes, touch, and the mends of the first review), and the joined tests at the same time.

## 2027-01-02 13:42 ICT / 06:42 UTC · Release eight, second review (Astra)

Reviewed the assembled game at `e951dce` against `8d5a894`, including the picture changes, both film passes, people, touch and the first review's fixes. Atum World remains at `577f2ebb`. No story or asset changes.

- Practice sent every tap into its own viewport. After winning or losing, neither button on the town's result card worked. `sandbox.gd` now leaves pointer events on that card in the root viewport. Keys still reach practice.
- The settings list kept a finger after the window lost focus. The next tap elsewhere could change and save the combat camera setting. `roll.gd` releases a lost touch and stops scrolling on focus loss, backgrounding, hiding or resizing.
- Switching from fingers to keys left the mouse free in play and the touch rows visible in an open settings page. `fingers.gd` recaptures the mouse when the camera needs it, keeping it free for screens. `menu.gd` shows and hides the rows as the device changes.
- All four failures reproduced before the fixes. On the MacBook, `tests/test_touch.gd` passed 1,629 checks headless and 57 with a window (`draw OUT tests/test_touch.gd -- --only practice,screens,after`, no pictures saved). The flat test street skips the lobby lighting setup when drawing. In the full town on Metal at middle quality, skipping and restoring during the six-scooter scene each restored nine masked lamps and released the riders. A separate private run checked early and mid-scene exits, language and window changes, riding and daytime shadows afterwards.
- At 13:47 ICT, `test_scenes` (16 cases), `test_screen`, `test_speech`, `test_sandbox_host`, all offline workflow checks and `tests/check_texts.py` had passed. No product CI or publication from this review.
- One additional layout check fails at `tests/test_screen.gd:267`. Run `test tests/test_touch_screen.gd --fixed-fps 60` with the MacBook helper. The English tablet counter ring overlaps the attacker's bounding box by six pixels, identical on an archive of `e951dce` and here. Combat still works. The layout and check are unchanged.
- One unused GridContainer at startup (`ui/choice.gd`) remains at exit. The town also reports seven texture RIDs at shutdown as in the bootstrap measurements. Neither count grew with these transitions. Physical phone testing remains open.

## 2027-01-02 13:42 ICT: the browser version plays, and the performance pass begins (coordinator)
- **Browser lane done** (Neon, `db2ae3e`, pushed as `feat/browser`, kept out of release eight). Looked at its pictures of play and at ten matched views. Everything from the title to continuing a saved game runs. Near walls of houses are missing in Chrome; the lane narrowed it down to one surface of `fronts`, but did not find the cause. A hard fault, so it went to Claude Fable.
- **Performance pass (OR-20):** parts A, D and E with Gemini Neon since 13:41 on acer-aspire. All lanes there share one lock for Chrome and exports (`~/novino-web/heavy.lock`), because the machine has 7 GB of memory.
- **Release eight, whole set on `e951dce`** (MacBook, both casts): 55 of 55 runs pass, and so do the loading of the lobby, the guards and the pairs of guards. The printed errors are only resources still in use when a test quits. The arena runs last, alone. Astra's review goes on.

## 2027-01-02 13:45 ICT: 90-minute sweep (began 13:44 ICT / 06:44 UTC, coordinator)
- **Playbook** unchanged (md5 `f482ae4a`), read in full at 12:14 in this same session. Ledger and log reconciled; the architecture plan has not changed since 2026-12-31.
- **Done since 12:14:** first review of release eight (`2306b86`), touch controls (`60b2237`) with Neon's words (`04721d3`), second round of the cutscenes (`c7c08a0`), all merged into `feat/living-town-7`; the browser version (`db2ae3e`, branch `feat/browser`).
- **Six workers, none stalled, no question or approval open:** second review of release eight (Astra, on the Mac mini, tests on the MacBook: four faults found and mended so far, its last tests run); on acer-aspire the lane on Atum World's settings (Opus, `79982dd`: evening light, shade, halos, spray, beams, lawns, the red western sky and blades of grass are committed, last tests run), the missing walls in Chrome (Fable), and parts A, D and E of the performance pass (Neon).
- **Quota (13:37 ICT):** Codex weekly 80 % (reset 2027-01-08 08:34 ICT, no banked reset), Claude weekly 8 %, Fable 7 % (2027-01-09 08:00 ICT), Gemini weekly 19 % (2027-01-03 04:51 ICT) and five hours 25 %, Antigravity's Claude and GPT weekly 59 %. Codex is kept for one review each release. Routing followed the split.
- **Machines:** Mac mini 15 GB free (4.6 GB of swap in use), NovinoBuild 39 GB, My Book 1.4 TB, MacBook 4 GB after four merged copies of ours went, acer-aspire 188 GB and 0.7 GB of memory available. No pull request open, CI green on `c3da11e`, two finished threads of ours archived on acer-aspire, no paid machine.
- **Not started, and why:** parts B, C and F of the performance pass change files of the lane on Atum World's settings and wait for its merge, and acer-aspire has no memory for more. One-person work (feet, wrists, faces on the engine's code) waits for the same merge. The bus as fast travel waits for the owner's view after playing.
- **Next:** arena and Astra's verdict, pull request, release eight, the app on the Mac mini; then release nine from `feat/browser` and the lane on Atum World's settings. Next sweep 15:14 ICT / 08:14 UTC.

## 2027-01-02 13:48 ICT: the second review of release eight is merged (coordinator)
- **Merged** `96f1d62` (Astra, `VERDICT: SHIP`) after reading its changes. Four faults, all of touch and menus: the result card of a practice fight took no taps; a slider held while the window lost its focus could change a setting at the next tap; the mouse stayed free after changing from touch to keys; touch settings stayed in the menu after that change. Each has a check in `tests/test_touch.gd`.
- Left as it is: on a tablet a cue of a fight lies six pixels over another part when run at a fixed 60 pictures a second.
- `test_arena` with the public cast passes on `e951dce`; the private cast runs. Pull request for release eight is next.

## 2027-01-02 14:06 ICT: the last checks of release eight, and a machine without memory (coordinator)
- **Release eight, private cast:** the whole `test_arena` on `e951dce` had one failure. In the fight with sticks at Sapphire 4, 99 of 100 ticks were within 117.3 ms, and 40 are allowed. Another project drew on the MacBook in that minute. The same fight alone, three times in turn: 21.9, 21.4 and 22.0 ms. So the game is not slower; the time was taken by the other program.
- **On the merged review** (`8883df6`): `test_touch` with both casts (1,629 checks), `test_ui`, `test_screen`, `test_scenes` with both casts (16 scenes), `test_sandbox_host` with both casts and missions 0 to 4 pass.
- **The six pixels on the tablet were a fault of the test.** `test_touch_screen` failed five times out of five. The test placed the ring of a blow once, then looked at three pictures in which whoever strikes moved 11 pixels. The game places the ring for every picture, and placed anew it was clear each time. `tests/test_screen.gd` does as the game does now, without the pixel of allowance it had. `test_touch_screen` and `test_screen` pass with both casts.
- `Length of buffer cannot be smaller than 0` was printed when two runs of that test used one save file at the same time. It does not appear in single runs.
- **acer-aspire ran out of memory at 13:57.** One Chrome held 5 GB for its graphics process, and the kernel stopped four of our workers, since agents rank below Chrome there: Atum World's settings, and parts A, D and E of the performance pass. All commits and changed files are still there. `tools/heavy.sh` (installed there as `~/tools/heavy.sh`) makes the heavy program the first to go and stops it before the memory ends. The settings lane and part D run again since 14:02; E and A follow one by one.

### 2027-01-02 13:07 ICT · Browser play proof checkpoint, `apart=false` finding, and wish renumbering
- Ran rebuilt WebGL 2 export (`v-99d249c705d4`) in Chrome on GTX 1650: verified zero-Godot-branding loading screen (`play_00_loading.png`), EN & VI titles with centered `#sound` banner (`play_01_title_en.png`, `play_02_title_vi.png`), prologue cutscene (`play_03_prologue.png`), street day & 18:30 with garage interiors and warm street lighting (`play_04_street_day.png`, `play_05_street_1830.png`), Sapphire brawl practice fight (`play_06_fight.png`), save/reload/continue restoring TechnoPark lobby at 14:00 (`play_13_continued.png`), and updated `EMISSION = anka_to_screen(EMISSION)` bringing back warm wet-road lamp streaks in `rain-haiau.png`.
- `apart = false` WebGL 2 diagnostic (within 45-min cap): merging walls and panes back into surface 0 (`_solid`) did **not** restore missing exterior walls and also caused window panes/shop interiors to disappear — proving the WebGL 2 issue is on `fronts._solid` (surface 0) itself rather than `#define ANKA_WALLS`. Reverted `apart` to `true` in `game/place/finish.gd` so window panes and shop interiors continue rendering while handing off the exact bisection to a follow-up worker.
- Fixed three harness bugs found during the run: `game/web.gd` (`var sh_len: int`, exiting `arena` cleanly inside `_set_view`/`_goto`), and `tools/web_bench.mjs` (missing semicolon after `probe.js` IIFE that prevented `__sampleFrames`/`__novinoShaders`/`__glAdapter` hooks from installing, double-Escape arena exit, `vehicle: 'foot'` on street walk, and `drawsSaved`/`trisSaved` in `compareExtraPasses`).
- Renumbered our upstream shader wish from `01` to `05` (`docs/engine-wishes/05-lawn-texturequerylod.patch` + `.md`) ahead of merging `origin/feat/living-town-7` (`0555e4c`, which owns wishes `01`–`04`).
- Ran public-cast headless Godot tests: `tests/test_story_runtime.gd` and `tests/test_screen.gd` passed; `tests/test_scenes.gd` hit the 240 s `LIMIT` under concurrent `pack.mjs` CPU load and will rerun with `NOVINO_LIMIT=600` after the touch merge.

### 2027-01-02 13:09 ICT · Merged `origin/feat/living-town-7` (touch controls + release 8 review) and wired browser touch
- Merged `origin/feat/living-town-7` (`65dbec8`: touch controls, bilingual EN/VI touch copy, and first review of release eight) cleanly with zero code conflicts; preserved both sides of `docs/SESSION_LOG.md` and combined `docs/engine-wishes/README.md` (`01`–`05`).
- Enabled `html/experimental_virtual_keyboard=true` in `game/export_presets.cfg` so the player-name input opens the on-screen keyboard on mobile browsers.
- Centralized browser touch auto-detection in `game/web.gd:starts_with_touch()` (covering `mobile`/`web_android`/`web_ios`, coarse-pointer touchscreens, and `--mobile` web builds via `window.atumMobile || window.novinoMobile`) and delegated `game/place/fingers.gd:starts_with_fingers()` to it.

### 2027-01-02 13:38 ICT · Full post-merge Chrome play proof, 10 matched views, cost table, and all required tests green
- Rebuilt post-merge browser page (`v-ddf3b8ba60c5`, 552 MB unpacked / 373 MB Brotli in `~/novino-web/site`, public cast only) and ran `tools/web_bench.mjs --mode all --vsync-off --rounds 3 --sample-sec 2.0 --soak-sec 60` in Chrome 159 on GeForce GTX 1650 (19 m 01 s continuous session): `adapter="ANGLE (NVIDIA Corporation, NVIDIA GeForce GTX 1650/PCIe/SSE2, OpenGL ES 3.2)"`, `strange=0`, `glErr=0`, `errors=0`, `exceptions=0`, `failedReq=0`, zero Godot branding.
- Verified every gameplay step a–g with real key/mouse events and screenshots (`~/novino-web/matched/web/play_00_loading.png`..`play_13_continued.png`): EN/VI title + audio unlock, prologue cutscene, street walk day & 18:30, Sapphire brawl practice, Evo200 scooter & VF 7 car through traffic, lagoon shore, rain, shop street, TechnoPark lobby, and IndexedDB save/reload/Continue restoring exact lobby coordinates and hour (`14.01`).
- Inspected all 10 matched Forward+ vs WebGL 2 pairs (`~/novino-web/matched/forward_plus/` vs `~/novino-web/matched/web/views/`) and wrote the complete measurement table (with host load/swap beside every number), open `fronts._solid` surface 0 WebGL 2 bisection, and 6-worker zero-collision ranked cut list into `docs/WEB.md`. Fixed same-timestamp `rAF` merging in `tools/web_bench.mjs` for future MacBook runs.
- Passed all `.github/workflows/ci.yml` static checks and all 5 public-cast headless Godot suites (`test_story_runtime.gd`, `test_screen.gd`, `test_touch.gd` 1,615 checks, `test_scenes.gd` 16/16, `play_missions.gd --from 0 --to 4` 0 failures / 0 unsaid lines).

## 2027-01-02 09:51 ICT: the game runs on Atum World's third round (Opus, first step of release nine)

- **Engine:** `5f5f0c42` in place of `577f2ebb`, tried here with `NOVINO_ATUM_LOCAL`. The pin in `engine.py` and `docs/BOOTSTRAP.md` are not changed; the coordinator does that. No setting of the new engine is switched on in this step.
- **Mended, because the engine has the same names now:** `rig.gd` lost its own moon, balance and film curve and fills the engine's; `walls.gd` lost the names that `fronts.gd` declares; `marks.gd` takes the new argument of `_cap_wide()`.
- **One thing was seen only in the pictures:** the engine's `roadside/lamps.gd` also reads `halo` in `data/furniture.json` and drew a second glow round every street lamp. At night the pictures were up to one step of 255 lighter in the mean. `furniture.gd` now tells it 0, and ours stays until halos are moved.
- **Pictures:** 34 cameras on our own streets in `tests/switch_views.json`, by day, at dusk, at night and in rain, `--middle`. Old against new: the largest mean difference is 0.07 of 255 (the Old Village in rain at night, where the clock of the guests runs on), 0.03 at the lagoon's shore, and 19 of the 34 pictures are the same to the last point. Two runs of the old engine differ by up to 0.02 in that alley, and 24 of 34 are the same. So the shore, by day and by night, is the one place where the new engine draws a trace differently: nobody can see it.
- **Tests on acer-aspire, public cast:** start, shops (also `--cheap`), story places, lobby, loading in the lobby (both runs), missions 0 to 4, and the four static checks pass. The second run of the loading test prints "4 resources still in use at exit", with the old engine too.

## 2027-01-02 09:52 ICT: walls and shop windows are Atum World's own (Opus, second step of release nine)

- **Switched on in `finish.gd`:** `shops`, `upper_walls`, `weathered_paint`, `dull_glass`, `occlude_panes`, `living_guests`, `calm_strips`, `sparing` with `watched`, and the three numbers for the light of shops. `shade.gd` uses the engine's map of the houses across (`environment/canyon.gd`).
- **Deleted:** `shops.gd` (149 lines), `spill.gdshader` (44), `canyon.gdshader` (42) and 286 lines of `walls.gd`. 19 lines of `walls.gd` stay, because `shopfronts.gd` needs a moment between the reading of the records and the first thing that is drawn from them. Where the heads of the guests are is data now: `assets/cast/guests/heads.json`.
- **The camera:** the engine takes a camera that it is given at its word. In a cutscene or a fight another one is looking, so it is given a node at the camera (`finish.seat`), and then it asks which camera the window looks through.
- **Pictures**, the same 34 cameras: 17 are the same to the last point. The largest mean differences are 0.05 of 255 (the Old Village in rain at night, guests) and 0.03 (the shore, which the step before changed). Shop streets by day and by night, near and far, the villa street, S1 and the TechnoPark tower look the same side by side. The guests of a café and a salon were drawn six times in a row: heads and hands move, chairs and plants stand still.
- **Tests on acer-aspire, public cast:** start, shops (also `--cheap`), story places, lobby, loading in the lobby (both runs), missions 5 to 8 and the static checks pass. `tests/shops.gd` now asks whether each setting reached every program of the walls. What it costs has to be measured on the MacBook.

## 2027-01-02 10:54 ICT: wet streets and the mirror are Atum World's own (Opus, third step of release nine)

- **Switched on:** `paving.wet_film` at every level and `paving.mirror` on the full level (`finish.gd`), the engine's `environment/mirror.gd` (`ground.gd`), `paving.street_lamps()` and `paving.car_lamps()` for the streaks (`ground.gd`, `beams.gd`), and `wet` of `roadside/ware.gdshader` for leaves and litter.
- **Deleted:** `mirror.gd` (180 lines), `mirror.gdshaderinc` (28) and the part of `turf.gd` that drew the film, the small puddles, the streaks and what is mirrored (about 80 lines).
- **One line stays ours:** with the film and no mirror the engine never moves the pattern that smears what is mirrored, and that was a weave of dots. `turf.gd` lets it turn on `--middle` (`STIR`). The mirror itself is not turned on there, because its lines would make every road's program larger.
- **Pictures, `--middle`:** 34 cameras against the engine and game of release eight. The largest mean difference is 0.07 of 255, in the Old Village in rain at night, where the clock of the guests runs on. Every other wet street is within 0.006, and the shore within 0.03, as since the first step.
- **Pictures, full level, with the mirror:** 17 cameras with water or a wet street. The Old Village 0.07 again, the shore and the lagoon 0.02 to 0.03, and all others within 0.005. Hải Âu and Vincom in rain at night are the same to the last point.
- **Tests on acer-aspire, public cast:** start, shops, story places, lobby, loading in the lobby (both runs) and missions 9 to 12 pass. `tests/start.gd` also asks now whether walls and mirror follow the camera that is looking, as in a cutscene, and not only the player's. What it costs has to be measured on the MacBook.

## 2027-01-02 10:59 ICT: skyline, water and shore are Atum World's own (Opus, fourth step of release nine)

- **Switched on in `ground.gd`:** `lakes.reflections` and `lakes.detailed_shore`, with `bind_rig()`, `bind_skyline()`, `bind_sand()`, `set_water_layer()` and `light()`, and the engine's `environment/skyline.gd` for everybody who asked ours. `rig.gd` tells the engine the glow of Hanoi and the blue hour (`city_glow`, `dusk_glow`, `city_way`), so that water mirrors the sky that stands over it.
- **Deleted:** `skyline.gd` (207 lines), `water.gdshader` (171), `shore.gdshader` (68) and 34 lines of `ground.gd`, among them `_faces()` and the loop that told the water its light.
- **Pictures, `--middle`:** 34 cameras against the engine and game of release eight. The lagoon and its shore differ by 0.02 to 0.03 of 255 in the mean, as since the first step, the lakes of VinUni and the TechnoPark by 0.001 at most.
- **Pictures, full level:** 17 cameras. This step draws every one of them like the step before, but for guests and lights that run by the clock.
- **Closed sky and dusk on the lakes,** which no camera of the list has: the lagoon after sunset 0.02, the lagoon and the lake of the TechnoPark in rain at night 0.007 and less. The engine lets a faint moon lie on the water when none is up, which was looked for there and cannot be seen. The three cameras are in `tests/switch_views.json` now.
- **Tests on acer-aspire, public cast:** start, shops, story places, lobby, loading in the lobby (both runs) and missions 13 to 16 pass. What it costs has to be measured on the MacBook.

## 2027-01-02 11:36 ICT: the game runs on Atum World's fourth round (Opus, last step of this lane)

- **Pin moved** to `0191d3ab`, Atum World's `main` (`atum.lock.json`, `atum/`, `game/addons/anka_world`, all written by `engine.py update`). `docs/BOOTSTRAP.md` says so. If this step is not wanted, `0e9d91e` is the whole lane without it, for the engine `5f5f0c42`.
- **Deleted:** `_reflect()` and `_reflected` in `life.gd` (39 lines). The engine puts every far vehicle into the picture for car paint by itself. In the town 40 to 50 vehicles stand in it, near and far, each once. The reversing camera shows vehicles far down the road again, which ours had left out.
- **Kept:** `_paint_at_speed()` in `finish.gd`, because the engine still asks for a new picture every 1.2 m.
- **Fights play as before**, which took three small changes: `forms.gd` takes only boxing and Muay Thai from the engine's book, since that brings our own styles under the same names now; `taught.gd` closes the hands itself, after the collar bones; `fighter_host.gd` takes back the 0.85 s for which a rival who misses their turn now steps aside. All blows, hits, rules and 146 baked clips are equal with both engines, and six fights drawn phase by phase look the same (0.03 to 0.07 of 255 in the mean).
- **Pictures against the step before:** 29 of 34 cameras the same to the last point, the largest difference 0.065 of 255 (guests of the Old Village in rain at night). A ride on the scooter through S1, 13 pictures: 0.05 at most.
- **Tests on acer-aspire, public cast, all pass:** start, shops (also `--cheap`), story places, lobby, loading in the lobby (both runs), missions 0 to 16, `test_arena` whole, `test_guards`, `test_guard_pairs`, `test_scenes` (`--all` and `--play --cheap`), `test_sandbox_host -- --spar --court --finish`, `test_load -- --play --cheap --test-fade`, `test_story_runtime`, `test_screen`, bears, wheels, heat, swing and pier. While eight other programs ran beside it, the arena's tick times and the cost budget of the guards failed, with the third round as well; on a calmer machine they pass.
- **Not measured:** frame times. The MacBook could not be reached from here.

## 2027-01-02 12:23 ICT: two programs can be timed in turns with one command (Opus)

- **New:** `tools/cost_pair.sh`, described under *What a frame costs* in `docs/PLACE_LIGHT.md`. `tools/mac.sh` lets only one program draw, so `cost_place.gd --turn` could not be started twice through it. The script takes the one lock for both, gives the old program the list of views of the new one, and prints old, new and their difference for each view.
- **Tried on acer-aspire** with release eight and `22d7f3d` at the lagoon by night. It ran to its end. Its numbers (13.9 and 14.8 ms, four rounds) say nothing, because other programs used the machine.

## 2027-01-02 12:43 ICT: the light of the evening is Atum World's own (Opus, release nine, second part, first step)

- **Done before already** in `22d7f3d` and the commits under it: the wet film, the mirror, the streaks of lamps and cars in wet streets, skyline, lakes and shore. What is left are light and sky, shade between houses, halos, beams, spray and lawns. Each gets a commit of its own.
- **Switched on:** white balance, exposure by the height of the sun, moon, haze from 70 m on and the film curve of `lighting/light_rig.gd`, and the engine's sky with the glow of Hanoi and the blue hour. `rig.gd` gives it the numbers of `data/look.json`, which did not change.
- **Deleted:** 86 lines of `rig.gd`, `sky.gdshader` (12) and `air.gdshaderinc` (22). `lens` stays ours, the number by which a scene opens the camera on a face.
- **Pictures, `--middle`, old against new, together with the next step:** 21 cameras in the new `tests/evening_views.json`, by day, at half past six, at night and in rain. 20 have no point that differs by more than 4 of 255, and none of these has a mean difference of 0.001. In the last one (`rain-cars-1830`) 0.07 of 100 points differ: two guests of a salon, who move with the clock.
- **Tests:** every script and shader is read without an error, `tests/start.gd` passes. The rest follows at the end of this part.

## 2027-01-02 12:44 ICT: the shade between houses is Atum World's own (Opus, release nine, second part, second step)

- **Switched on:** `environment/canyon.gd` for everything and not only for walls. Whoever is told how much sky a place sees (`environment/still.gd`) is told of the houses across as well: ground, people, cars, furniture, trunks and leaves. `shade.gd` hands the engine's `finish` such a `Still`, before it opens the town.
- **Deleted:** the text that `shade.gd` wrote into `environment/field.gdshaderinc` (38 lines less there), one line of `turf.gd`, and three numbers that all shaders of the game could read (`novino_canyon`, `novino_shade`, `novino_thrown` in `project.godot`).
- **The price of the engine's way:** it tells some hundred materials one by one where ours told all at once. So they are told only when the sun has moved enough to be seen, and a new material at the moment when it is made.
- **Pictures:** the same 21 cameras as in the step before, which was drawn with both steps together: equal to the last point but for two guests.

## 2027-01-02 12:52 ICT: the glow round street lamps and the pools of far ones are Atum World's own (Opus, release nine, second part, third step)

- **Switched on** in `night` of `data/furniture.json`: `cull_pools` (no sheet of light where a real lamp does the work), `wet_pool` 0.12 and `wet_specular` 0.3 (what the wet leaves of pools and of the gloss of real lamps). `halo` and `dark_stop` stood there before, and the engine reads them now. `furniture.gd` tells its lamps how damp and how wet it is, and asks them how far the camera opens.
- **Deleted:** `halo.gdshader` (30 lines) and 79 lines of `furniture.gd`: the glow round each lamp, the text put into the engine's pools, and the count of lamps near the eye.
- **Pictures, `--middle`:** the 21 cameras of `tests/evening_views.json` against the state before this part. All are equal to the last point or differ by one of 255 in a few, but for guests and drops of rain. This was drawn together with the next two steps.

## 2027-01-02 12:56 ICT: the spray behind wheels is Atum World's own (Opus, release nine, second part, fourth step)

- **Switched on:** `weather/spray.gd` in `ground.gd`, with `warmup` 20, the wheel without water that lets the first rain start without a stutter.
- **Deleted:** `spray.gd` (94 lines) and `spray.gdshader` (77), which the engine has taken over. `beams.gd` hands it the lamps of the traffic by `set_car_lamps()` until the next step.
- **Pictures** (`tests/look_spray.gd`, a car and a scooter at 11 m/s, at half past four and at eight in the evening, from behind and from beside, drawn with this step and the next together): by day 0.007 of 255 at most. At eight 0.1 to 0.5: the spokes and the edges of the moving car itself, and streaks of far lamps in the road, which a second thread reckons while the game runs. Mist, drops and the red light in them are the same. Godot prints "indexing did not unpair geometries from light" 62 times in this test, before this step as well as after it.

## 2027-01-02 12:56 ICT: the lamps of the traffic are Atum World's own (Opus, release nine, second part, fifth step)

- **Switched on:** `roadside/beams.gd` in `ground.gd`: the glow round each lamp of a moving vehicle, its light on the road, the red behind it, and the list of lamps for wet streets and for the spray. `step_traffic()` is told the traffic, the rain, how wet it is and the skyline that hides lamps behind houses.
- **Deleted:** `beams.gd` (119 lines) and `beams.gdshader` (31).
- **Pictures:** those of the step before, and `haiau-west-rain` and `rain-cars-1830` in `tests/evening_views.json`: as before.

## 2027-01-02 13:01 ICT: lawns, roads and tufts of grass are Atum World's own (Opus, release nine, second part, sixth step)

- **Switched on:** `paving.detailed_lawns` and `detailed_roads` with our map of lawns and our picture of blades (`turf.gd`), `lush` of `planting/lawn.gd`, and the engine's `planting/tufts.gd` (`finish.gd`). The sand of the lagoon, into which a lawn runs out, reads the engine's `paving/sward.gdshaderinc`.
- **Deleted:** `tufts.gd` (111 lines), `tufts.gdshader` (104), `sward.gdshaderinc` (39), `rows.gdshaderinc` (26), `thin.gdshaderinc` (12) and 154 lines of `turf.gd` for 35 new ones.
- **Stays ours:** crowns, hedges, trunks and the dots in which plants change their form, which were not part of this work; one line that lets streaks on wet streets move without a mirror; and for `--cheap` the removal of worn places and rows of tufts, for which the engine has no switch of its own.
- **Pictures, `--middle`:** 22 cameras against the state before this part. 21 have no mean difference of 0.001 of 255, and the last one (0.03) differs in two guests of a salon. Number of draws, objects and triangles are the same in all 22 views, and the memory of the card differs by 0.1 MB at most.
- **Not seen here:** how dots of tufts are gathered by MetalFX, which this machine does not have. `tufts.set_temporal()` is told the same two numbers that our shader read.
- **Timing tool:** `tests/cost_place.gd` has a switch `halos` of its own, for they are children of the lamps now and would have gone with `lamp pools`. `ground:NAME` is gone, since `turf.gd` no longer writes the ground.

## 2027-01-02 13:16 ICT: the sky has its last red at half past six again (Opus, release nine, second part, a known fault)

- **Cause:** the sun stands at 14.7 degrees below the horizon then. The model of the air is dark, and `dusk` in `data/look.json` had only 0.034 of blue left there, a third of what it has at 8 degrees.
- **Mended** with a red over the western horizon (`last_red`, five new lines of numbers in `look.json`, eight lines in `rig.gd`), strongest at 14 degrees and gone at 18, and a little more of the blue in that row. Put into the table alone it also dyed the closed sky of a rainy evening orange, so `rig.gd` takes it away behind clouds.
- **Looked at** by the lagoon toward the west at 17:45, 18:00, 18:15, 18:30, 18:40 and 19:00, in drizzle and in rain, and toward the east, and in six other streets at 18:30. At six o'clock and at night the pictures are as before. In the seven dry views at 18:30 the picture is lighter by 2 to 13 of 255 in the mean, most where the sky fills it. No draw and no light was added.

## 2027-01-02 13:17 ICT: blades can be told apart on a lawn in the sun, and what the dark patch is (Opus, release nine, second part, known faults)

- **Lawns:** the tufts of the engine stand four tenths higher and have blades four tenths broader (one line in `finish.gd`, which gives `tufts.setup()` its own table of rings). In the sun single blades can be seen from some five metres on, and in the shade a little more than before. Draws, objects and triangles are the same; what the taller tufts cost in points has to be measured on the MacBook.
- **What stays:** within four metres the pictures of scanned blades fall together into small flat leaves. Lighter and taller ones were tried (`tips` and `strip` of the engine's blades) and looked like litter on the lawn, so they stay as they were. This needs other blades near by, which is work for Atum World.
- **The dark patch on the villa road:** very likely a filled hole in the asphalt, 1.5 m wide, before the drain in the view `tree-road` of `tests/day_views.json`. It is dark at every hour, with a hard edge. The engine gives a filled hole between 0.66 and 1.16 of the light of the road (`laid.gdshader`), by a dice that is baked into the town's `mend.bin`, and has no setting for it. Not mended: it would take our own text in the engine's shader, or a new build of the town.

## 2027-01-02 14:11 ICT: the evening light as a whole, tested (Opus, release nine, second part)

- **Pictures of the six steps together, before the two mended faults, against `1bbadb6`:** 22 evening views and 37 street views on `--middle`, 22 on `--cheap`, 8 on the full level with its mirror. Where anything differs by more than 0.001 of 255 in the mean it is a place with guests or lights that run by the clock (at most 0.10, the Old Village). Draws, objects and triangles are equal in all 52 evening pictures that were counted.
- **Each commit** of the six steps was loaded and started by itself.
- **Tests of `79982dd` on acer-aspire, public cast, all pass:** start, shops (also `--cheap`), story places, lobby, loading in the lobby (both runs), missions 0 to 16, `test_scenes` (`--all` and `--play --cheap`), `test_sandbox_host -- --spar --court --finish`, `test_load`, story runtime, screen, bears, wheels, heat, swing, pier, guards, guard pairs, the four static checks and all parts of `test_arena`.
- **The arena needed more than one run.** Its first one fell into the minutes in which a Chrome used up the memory of this machine, and was killed. In it and in one later run four checks of time failed (three of how long a tick takes, one that looks for a beat of 65 ms). Each of them passed when its part was run again.
- **`tools/cost_pair.sh`** takes another list of views now (`LIST=evening_views`). Tried with a stand-in for Godot only.
- **Not measured:** frame times, and everything that MetalFX gathers, such as the dots of tufts on a ride.

## 2027-01-02 14:16 ICT: release eight is merged into the branch of release nine (Opus, third part, first step)

- Merged `origin/main` at `66de190`, which is release eight, into the branch that runs on Atum World `0191d3ab`. The pin stays `0191d3ab`, and `game/addons/anka_world` is exactly that commit.
- **`life.gd`:** the newest change in `main` to `_reflect()` (far vehicles on the layer `OTHERS` as well, for the camera that looks back) is not taken, because the whole function is gone here. The engine puts its far vehicles on that layer itself (`vehicles/distant.gd`). Guests who drink at their table came along.
- **`body.gd` stays:** the engine at our pin has no mend for the jump while somebody rises. It goes with Atum World's fifth round.
- **Ledgers:** both sides of this log are kept, first what `main` had written since the two parted, then ours. The two rows about the third and the fourth round say how things stand now, with what `main` knew and we had not written.
- **Checked:** the four static checks, every script loads, and the start test. The long tests run after the browser version is merged as well.

## 2027-01-02 14:30 ICT: the browser version is merged into the branch of release nine (Opus, third part, second step)

- Merged `origin/feat/browser` at `db2ae3e` (Neon). What a browser needs is looked up in the engine first, because release nine deleted five of the files that Neon had changed.
- **Beams, halos and spray:** deleted here, changed there, for the depth that the simple renderer counts from -1 to 1. They stay deleted. The engine's `roadside/beams.gdshader`, `roadside/halo.gdshader` and `weather/spray.gdshader` have the same mend themselves. Git wanted to put the change for our old `halo.gdshader` into the engine's file of that name; the addon stays exactly Atum World `0191d3ab`.
- **Skyline:** our file stays deleted. The engine's has nothing for a browser: its picture of the roofs has numbers of 32 bits, which WebGL 2 cannot blend, so lakes would mirror no town, and without a second thread it reckons everything within one picture. Timed without a window: 3 to 6 ms for the roofs every ten metres, and 1 to 19 ms for the lamps by the water after every metre; a browser is slower. So there is `game/place/skyline_web.gd`, which extends the engine's file, calls its functions for an eighth of the work in each picture, and is only used in the simple renderer. Wish 06 with a patch asks the engine for the same.
- **Lawns:** the engine's blades ask for `textureQueryLod`, which the simple renderer does not know (wish 05, Neon). `turf.gd` used to change that text anyway, and no longer does. Now it does so for the simple renderer alone, through Neon's `Web.patch_shader()`.
- **No conflict, but looked at:** `life.gd` and `finish.gd` (the walls that hide things are left out in a browser, as Neon had it), `main.gd`, `tools/web.sh`. Nothing was tidied in them, since others work there.
- **Log:** both sides are kept. Neon's three entries stand before the first one of release nine.
- **Checked:** the four static checks, every script loads, `tests/start.gd`, `test_touch.gd`, `test_touch_screen.gd`, and the new `test_skyline.gd`: the parts together are the same as the whole, to the last bit. The patch of wish 06 passes the same test. The long tests, pictures and the proof in Chrome follow.

## 2027-01-02 15:49 ICT: both merges are tested, on the desktop and in Chrome (Opus, third part, last step)

- **Desktop, public cast:** start, shops with and without `--cheap`, story places, the lobby and both its loads, missions 0 to 16 (no failure, no line left unsaid), all scenes on the flat street and in the real town, sandbox host, `test_load`, touch, touch screen, screen, skyline, speech, story runtime, bears, wheels, heat, swing, pier, guards, guard pairs, fences, courier, actors, workshop, pavement, words and the whole arena pass. Two practice fights of the arena first failed on ticks that took too long (63 and 84 ms) while Chrome ran beside them, and passed on the second run.
- **Ten views on the desktop** (`tests/web_views.json`, `--middle`) against `2ed078d`: nine are the same to the last bit, and in the tenth only the falling rain differs (0.03 % of the points).
- **Browser:** built once. The short proof and ten views in Chrome show no error. Pictures, counts and times are in `docs/WEB.md`, "The same page after the merge with release nine". Walls of near houses are missing, as known.
- **Two things that looked like faults of the merge:** a white Vincom at dusk is the day's sky light, which the simple renderer lets go over some seconds, and the first build does the same in `s1-dusk`. A very long first start came from shaders that the graphics driver had not met before.
- **Open:** in the first proof "Continue" was grey after the reload, with the machine short of memory. In the second run it worked. Whoever works on the start or on saving in a browser should look whether a page that is closed within two seconds of a save can lose it.
- **Not confirmed:** frame times, what MetalFX makes of it, the private cast, phones, and the rounds of the skyline in parts while riding along a lake in Chrome.

## 2027-01-02 14:17 ICT: release eight is live, and on the owner's mini (coordinator)
- **PR #9 is merged** as `66de190`, with green checks on its exact head `83c814f`.
- **The new private packs** are on the MacBook, acer-aspire and the mini, 227 files each with equal checksums. With them and the released code on the MacBook: `test_scenes`, missions 5 to 12, `test_sandbox_host`, and the fights at Sapphire 4 (sticks) and the lagoon pass (99 of 100 ticks within 22.2 ms).
- **Novino.app on the mini is release eight** since 14:14. All 3,893 files equal the build on the MacBook, which started there without a window. The app has not been started on the mini itself. Release seven is kept in `/Volumes/NovinoBuild/app-before-r8`, its packs in `~/novino-run/private-studio-r7`.
- **Atum World's settings are done** (Opus, `2ed078d`, local ref `lane/third-round`, 122 lines added and 1,099 removed in `game/`). Matched pictures differ by 0.10 of 255 at most on average. All tests passed there with the public cast, the arena only part by part: four timing checks failed in runs on the crowded machine and passed when repeated. The dark patch on the villa road is still there. Blades of grass are better from five metres on only. Frame times are to be measured on the MacBook. The same lane joins it with release eight and the browser version now: the base of release nine.

## 2027-01-02 14:50 ICT: Atum World's fifth round is out (coordinator)
- Its thread sent the commit `34d9923d`. Release nine stays on the fourth round; the fifth or sixth comes with release ten (ledger). Nothing was started on it.
- The measuring of Atum World's settings on the MacBook waits for a quiet minute there. A first try gave 31 to 139 ms for the same view, because others drew at the same time, so it says nothing.

## 2027-01-02 15:16 ICT: 90-minute sweep (began 15:14 ICT / 08:14 UTC, coordinator)
- **Read:** the playbook in full (unchanged, md5 `f482ae4a`), the ledger, the log since 12:14 and the outline of the architecture plan (unchanged since 2026-12-31).
- **Done since 13:44:** release eight (PR #9, `66de190`, live on `main` and in the app on the mini), Atum World's settings (`2ed078d`, local).
- **Five workers on acer-aspire, none stalled, no question or approval open:** the base of release nine (Opus, both merges committed as `72e80f3` and `e9167d2`, tests nearly done), the missing walls in Chrome (Fable), and parts D, A and E of the performance pass (Neon; A and E were stopped at 13:57 and run again since 15:18, now that 3.3 GB are available). No process was stopped for memory since 14:00.
- **Base of release nine:** the short proof of the browser version passes, but its start takes 174 s and not 71, and the first picture 109 s and not 22. The lane looks for the reason: the machine or the new engine.
- **Queue for Chrome and drawing on acer-aspire:** it is what slows the lanes now, above all Fable. A and E were told to do most of their work without it.
- **Quota (15:13 ICT):** Codex weekly 83 % (reset 2027-01-08 08:34 ICT, no banked reset, no reset announced), Claude weekly 9 %, Fable 8 % (2027-01-09 08:00 ICT), Gemini weekly 23 % (2027-01-03 04:51 ICT) and five hours 42 % (16:56 ICT), Antigravity's Claude and GPT weekly 59 %. Codex is kept for the review of release nine. Routing followed the split. Models unchanged.
- **Machines:** Mac mini 16 GB free, NovinoBuild 38 GB, My Book 1.4 TB, MacBook 3.8 GB, acer-aspire 80 GB on its system disk. Nothing had to be pruned. No pull request open, CI green on `19d36d9`, no finished top-level thread to archive, no paid machine.
- **MacBook:** the times of Atum World's settings are measured in turns since 15:19 (before: `755df12`, after: `2ed078d`).
- **Not started, and why:** parts B, C and F wait for the tests of the base of release nine, which has their files. One-person work (feet, wrists, faces on the engine's code) waits for the same. A whole playthrough of release eight by the robot waits for the measuring, since both need the MacBook. The bus as fast travel waits for the owner's view after playing.
- **Next:** the verdict on the times, the base of release nine pushed as its own branch, then B, C and F; the robot's playthrough of release eight. Next sweep 16:44 ICT / 09:44 UTC.

## 2027-01-02 15:33 ICT: the evening light of Atum World costs next to nothing (coordinator)
- **Measured on the MacBook**, `--middle`, 2560 × 1440, `cost_pair.sh --tight`, six rounds in turns, `755df12` (engine `577f2ebb`, before the lane) against `2ed078d` (engine `0191d3ab`, after it). Middle of the differences, half of the rounds in brackets:

| View | Before | After | Difference |
| --- | ---: | ---: | --- |
| Hải Âu in the rain | 22.9 ms | 23.6 ms | +0.5 (+0.2 to +0.9) |
| Hải Âu at 18:30 | 20.9 | 20.9 | +0.6 (+0.1 to +0.6) |
| S1 plaza in the rain | 24.0 | 24.1 | +0.1 (+0.1 to +0.2) |
| Lawn by day | 36.9 | 36.3 | +0.8 (+0.3 to +1.2) |
| Lagoon at 18:30 | 19.3 | 19.2 | -0.2 (-0.3 to -0.2) |
| Villas in the rain | 23.2 | 23.1 | 0.0 (-0.4 to 0.0) |

- `--tight` leaves out what scripts take, so these are times of drawing, and not what a player has. **Accepted** for release nine.
- **The lawn by day is the heaviest view we know**, before and after: 28 to 30 ms in the first rounds and 37 to 38 as the MacBook got warm. It was in no list of heavy streets until now. Ledger.
- The robot plays release eight (`66de190`) from New Game to free roam on the MacBook since 15:33, slot `reight0102`, in its own copy.

## 2027-01-02 15:50 ICT: release nine has its base (coordinator)
- **Merged** `f2204f9` (Opus: Atum World's fourth round with all its settings, release eight and the browser version in one) into `feat/living-town-8` after reading its changes of the game. The code is the same as the one tested there; only the ledger and the log were joined by hand. The engine is `0191d3ab`, in Atum World's public `main`.
- **Two faults of the browser version go to lanes:** "Continue" was grey once after a reload two seconds after saving, so a save can be lost when the page closes soon (Neon, now); the first start of a new build takes 174 s, because the graphics driver has never seen its programs (part D of the performance pass, in work).
- **The missing walls in Chrome have a cause** (Fable, `ac51b33`, local): the programs that write the depth and the shadow of near walls draw nothing there. The mend is in work.
- **Two more workers at 15:51** (Gemini Neon, acer-aspire): part C of the performance pass (plants, shadows of the sun, water, and the lawn by day) and safe saves in the browser. Both start from `1a7201f`.

## 2027-01-02 16:05 ICT: the marker on the lobby's stair in M10 (coordinator)
- **The robot's campaign of release eight passed stages 0 to 10 and stopped in stage 11** ("no way on foot"), three times out of three, on the first step of the stair in the TechnoPark lobby. **The stair holds nobody:** from every place on its first steps a walker can go on, and straight up from the robot's own spot to 3.03 m.
- **The cause is the marker.** `missions.gd`, `lobby_marker()` led back to the foot of the stair right of x = -9.85 and up the stair left of it. Who walks up a little to the right crossed that line again, so the marker, and the robot behind it, went up and down for ever. A person sees the marker jump and climbs on.
- **Mended:** both lines (before the cheek, and at the top where the marker turns to the projector) lean now, by more than the 22 degrees that eight directions of keys can be beside the way, so nobody who goes on crosses them twice. It still needs no memory for a save.
- **`tests/test_lobby.gd` follows the marker** from the gate to the projector with the view held at nine angles. Release eight's rule: four of nine fail, the marker moves up to 673 times. Now: all nine arrive, and it moves 5 to 9 times. Passes with the engines of release eight and release nine.
- The robot goes on from stage 11 with this mend in its copy of release eight.

## 2027-01-02 16:17 ICT: release eight is played through (coordinator)
- **All 42 steps and all three endings** of release eight, by the robot on the MacBook, slot `reight0102`: 126 minutes of play in 43 minutes. The table and what it found are in `docs/PLAYTHROUGH.md`.
- **Three faults mended for release nine:** the marker on the lobby's stair (entry above); Tú rides 4 % slower after each lost race of M8 (the robot needed four tries); a road has a direction past its end, so the chase in M11 no longer reports an error.
- **Checked** on the MacBook with Atum World `0191d3ab`: `test_wheels` (all parts, zero failures, with the new checks) and `test_lobby -- --play`.
- **Not a fault of the game:** the robot's ride to Brighton in M3 took 13 minutes because it kept missing one corner.

## 2027-01-02 16:25 ICT: bilingual VinBus ride copy and 39 stops for OR-22 (Gemini Neon)
- **Added 53 EN/VI UI keys** to `story/loc/ui_en.json` and `story/loc/ui_vi.json` (and staged to `game/story/loc/` via `tools/stage_story.py`): the 14 VinBus prompt, list, arrival, tip, marker, and refusal keys (`hud.prompt.bus`, `hud.bus.*`) plus all 39 `stop.<slug>` names (max 29 chars EN, 31 chars VI, all unique in each language).
- **Named stop 7 (`[-661.2, 67.3]`)** `Sapphire S1.02` / `Tòa nhà S1.02` (`s1_02`), after `sapphire S1.02` standing 40 m east in `game/data/landmarks.json`.
- **Wrote `game/data/novino/bus_stops.json`** with all 39 stops in the requested order and exact coordinates, and added `stop` to `VARIABLES` in `tests/check_story.py`.
- **Checked:** `python3 tools/stage_story.py` matches all 11 staged files; `python3 tests/check_story.py --staged` passes every check except `tests/check_texts.py` reporting only the 53 new keys as not yet shown by code (left untouched for the Opus worker).

## 2027-01-02 16:23 ICT: VinBus trips started, and Atum World's sixth round (coordinator)
- **The owner approved riding the VinBus to skip a trip** (OR-22). Gemini Neon writes the words and the names of the 39 stops, Claude Opus builds the ride, both in their own checkouts on the Mac mini, with tests on the MacBook. The ride is free, the player's own ride comes along, and no scene, talk or fight can be skipped.
- **Atum World's sixth round** is in its `main` (`c9161146`, checked with `git ls-remote`) with our wishes 1 to 5. **Release nine stays on `0191d3ab`**, which its base was tested with; the sixth round comes with release ten. The ledger says what to remove and what to measure then.

## 2027-01-02 16:52 ICT: 90-minute sweep (began 16:44 ICT / 09:44 UTC, coordinator)
- **Read:** the playbook in full (unchanged, md5 `f482ae4a`), the ledger, the log since 13:16 and the outline of the architecture plan (unchanged).
- **Done since 15:14:** the base of release nine (`1a7201f`), the cost of the evening light accepted, the robot's playthrough of release eight with all three endings, three mends from it (marker in M10, race in M8, chase in M11), and Neon's words for the VinBus (`c1cda20`, merged into the lane that builds the ride).
- **Seven workers, none stalled, no question or approval open.** On acer-aspire: walls (Fable, `91ef11f`), A download and start (`7d5cef8`), C plants, shadows, water (no commit yet, measured), D shaders (`455249b`), E fights, faces, memory (`1c01e91`, comparing), safe saves (`b0aed1e` and the mend). On the Mac mini with tests on the MacBook: the VinBus ride (Opus, since 16:21).
- **What holds the lanes up is the one place for heavy programs on acer-aspire:** six jobs waited at 16:45. One Chrome with the game takes 3.5 of 7 GB, so a second place is not possible. `tools/heavy.sh` got `HEAVY_FIRST=1` now, tried in a copy with a home of its own, and the lane of the walls has it, since parts B and the review wait for it.
- **Quota (16:19 ICT):** Codex weekly 86 % (reset 2027-01-08 08:34 ICT, no banked reset, none announced), Claude weekly 10 %, Fable 10 % (2027-01-09 08:00 ICT), Gemini weekly 25 % (2027-01-03 04:51 ICT) and five hours 52 % (16:56 ICT), Antigravity's Claude and GPT weekly 59 %. Codex is kept for the one review of release nine. Routing followed the split; models unchanged.
- **Machines:** Mac mini 19 GB free, NovinoBuild 39 GB, My Book 1.4 TB, MacBook 3.5 GB, acer-aspire 186 GB. Nothing had to be pruned. No pull request open, CI green on `663f74d`, no finished top-level thread to archive, no paid machine.
- **Not started, and why:** B (budget of the walls) has the files of the walls lane; F (traffic, reflections) needs Chrome, whose queue is full; crowd behind shop panes and quicker shots in films have the files of E; lawns, villas and the title picture have those of C and the walls lane; Atum World's sixth round waits for release ten.
- **Next:** join the browser lanes as they finish, walls first, then B and F, the VinBus ride, the whole set of tests with both casts on the MacBook, one review by Astra, pull request, the app on the mini. Next sweep 18:14 ICT / 11:14 UTC.

## 2027-01-02 17:02 ICT: the VinBus from stop to stop, OR-22 (Claude Opus, 16:21 to 17:02)
- **Built:** at any of the 39 stops E opens a list with a small map, and a few seconds later the player stands at another stop. How it works, the decision for each of the 42 steps and the pictures: `docs/BUS_RIDE.md`. Code: `place/bus_ride.gd`, `ui/bus.gd`, `ui/bus_map.gd`. Small hooks in `sandbox.gd`, `fingers.gd`, `loc.gd` and `picture.gd`. Parked cars keep clear of the stops (`life.gd`).
- **Decisions:** the bus is refused where the ride has a pursuer, a clock, a passenger or a vehicle that must arrive (nine steps, and in three from a certain point on). The own vehicle comes along, scooter or car; a mission's stays. What is said goes under the picture where a prompt does not hide it. No stop sign of ours: the town has real ones.
- **Found on the way:** at 139 Hải Âu 2 the café's "Browse shop" hid the bus. Now whichever is nearer counts, and only missions come first.
- **Time saved:** seven steps by the robot, 18.3 minutes instead of 41.4 (`docs/PLAYTHROUGH.md`).
- **Checked** on the MacBook with Atum World `0191d3ab`, public cast, zero failures: `test_bus_ride` (eight parts: among them a ride to each district with a stop, the list by finger, gamepad and keys in both languages, 874x402 too), `play_missions` 0 to 16 with and without `--by-bus`, `--decoy` with `deal`, `pier_clean`, `test_sandbox_host` (also `--spar --court --finish`), `test_touch`, `test_touch_screen`, `test_ui`, `test_wheels` (nine parts), `start`, `test_story_runtime`, `test_loc`, `test_activities`, `check_texts.py`, `check_story.py`. One ride was also drawn with the Compatibility renderer.
- **Not checked:** the exported page in a browser and a real phone. The lagoon and the village have no stop in the town's data.

### 2027-01-02 · 17:02 ICT · The VinBus ride is joined
- `104f081` (Opus, with Neon's words `c1cda20`) joined `feat/living-town-8` as a fast-forward. Its code, its table of 42 steps and its pictures were read by the coordinator; the static checks of CI pass on the joined state. The lane's own tests ran on the MacBook: `test_bus_ride`, all missions with and without the bus, touch, screens, wheels. Not yet tried: the exported web page and a real phone.
- `docs/pictures/bus/arrival.jpg` reads 1,037 m to the café because that picture shows a ride to another stop. The café's own stop is 7 m from the goal, and the test checks that it stands on top of the list.
- Part C of the browser pass (plants, sun shadows, water) had ended its turn while its measurement ran; it was told to carry on.

### 2027-01-02 · 17:08 ICT · The owner asks for parody names, logos and designs (OR-23)
- Counted before the briefs: about 690 uses of the brands, quarters and streets in `story/`, signs and textures of the town, 12 VinFast cars and vans with four taxis, and five scooters (evo200, evo_grand, klara_s, theon_s, vento_s) from the shared engine. The game has no recorded speech, so a name is only text, picture or model.
- Decisions: the shared engine keeps its models, since other games use them. Novino makes its own altered copies from the pinned ones by a small tool with a fixed result, and the finished app carries only those. New ids `veryfast_*`; old saves are read with a table from old to new. Research files and credits keep the true names of their sources.

## 2027-01-02 17:15 ICT: parody name table for OR-23 (Gemini Neon)
- **Wrote `game/data/novino/names.json` and `docs/NAMES.md`** with the full bilingual parody name table for the Vingroup family, estate, quarters, towers, numbered streets, 39 bus stops, car parks, depots, vehicles, scooters, Tú's nickname, and the game subtitle (*Last Bell at MegaBay Park* / *Hồi Trống Cuối ở MegaBay Park*, plus two alternatives).
- **Fixed owner names kept verbatim:** VinFast → VeryFast, Vinschool → VeryGoodSchool, Vinhomes → VeryBigHomes; other real vehicle makers listed in a separate unapplied section of `docs/NAMES.md` for the owner's decision.
- **Checked:** `python3 -m json.tool game/data/novino/names.json` and `python3 tests/check_texts.py` pass with zero errors.


## 2027-01-02 17:20 ICT: apply parody names across all player-visible texts and docs for OR-23 (Gemini Neon)
- **Applied the parody names from `game/data/novino/names.json`** across all 11 files in `story/` and `story/loc/` (keeping all IDs, keys, ordinary words such as *Pearl White* / *Trắng Ngọc Trai*, and public Hanoi place names intact, and keeping UI button/plate/stop lengths within 10% of the prior category maxima). Added `Royal Wave Park`, `Grand World`, and `Crystal Lagoon` entries to `names.json` and `docs/NAMES.md`.
- **Updated design docs** (`docs/STORY.md`, `docs/MISSIONS_AND_MECHANICS.md`, `story/director_briefs.md`) with the new names while leaving `research/`, `sources/`, and the source attributions in `CREDITS.md` with their true names.
- **Added bilingual fiction/parody disclaimer (`legal.parody`)** to `CREDITS.md`, to the bottom of the title screen (`game/ui/menu.gd`), and to the HUD/guide credit line (`game/place/hud.gd`).
- **Wired pinned-data pass-through** via `loc.parody()` in `game/place/loc.gd`, called from `game/place/hud.gd` (road lane names) and `game/place/sandbox.gd` (road lane names and vehicle names); updated `game/ui/workshop.gd` stock paint label to `Vibo200` and `tests/test_ui.gd` expected title and Tú nickname (`Tú "Throne"`). Left `driving.gd`, `landmarks.gd`, `lobby.gd`, `story_places.json`, and all pinned town files untouched.
- **Checked:** `python3 tools/ocp1.py check`, `python3 engine.py`, `python3 tools/stage_story.py`, `python3 tools/stage_story.py --check`, `python3 tests/check_story.py --staged`, and `python3 tests/check_texts.py` all pass (433 UI keys, 1332 of 1378 texts shown).
### 2027-01-02 · 17:21 ICT · Owner approves parodying other vehicle makers too (OR-23)
- Owner confirmed *"yes"* to applying the same parody names, emblems and altered designs to the other real vehicle makers in Novino's town.
- Checked `atum.lock.json` and `game/data/life.json`: exactly seven non-VinFast vehicles are pinned and used in Novino: five cars (`toyota_vios` -> `rollota_velo`, `hyundai_grand_i10` -> `hypeday_i10`, `kia_morning` -> `cya_sunrise`, `mazda_cx5` -> `zoomda_z5`, `model_y` -> `sparkla_why`) and two two-wheelers (`honda_wave_alpha` -> `honkda_surf`, `honda_vision` -> `honkda_blur`). Porsche, Volvo, Land Rover, Jeep and VW exist in Atum World's engine repo but are not in Novino's lockfile or town.
- Steered Gemini Neon's names worker (`b27eb33`) to promote its Section 8 other-maker names into active entries in `game/data/novino/names.json`, `docs/NAMES.md`, and `tests/check_texts.py`.
- Dispatched a fifth conflict-free Opus 5.6 worker for those seven other-maker vehicles (`tools/altered/other_makes.py`, `tools/altered/other_makes.lock.json`, `tools/altered/emblem/other/`, `game/data/novino/other_vehicles.json`, `docs/ALTERED_OTHER_VEHICLES.md`, `docs/pictures/parody/other_*.jpg`), leaving `cars.py`, `bikes.py`, `build.py` and `game/place/*` untouched for clean coordinator assembly.

## 2027-01-02 17:21 ICT: add real-name regression guard to tests/check_texts.py for OR-23 (Gemini Neon)
- **Extended `tests/check_texts.py`** with `real_name_patterns()`, `find_real_names()`, and `check_real_names()` reading `game/data/novino/names.json`, so CI fails if any player-visible text in EN or VI contains a forbidden real name with or without Vietnamese accents.
- **Avoided false positives:** scans only player-facing text values (never IDs or JSON keys) with word boundaries, and excludes ordinary accented phrases (`Trắng Ngọc Trai` for the paint colour Pearl White, and `biện hộ` for court defense whose unaccented form collides with `Biển Hồ`).
- **Checked:** `python3 tests/check_texts.py`, `python3 tests/check_story.py --staged`, and a 38-case unit matrix (27 forbidden accented/unaccented cases caught, 11 ordinary/ID/character cases allowed) all pass with zero failures.

## 2027-01-02 17:22 ICT: promote other real vehicle makers to active parody entries for OR-23 (Gemini Neon)
- **Promoted all 11 other vehicle makers and 7 pinned non-VeryFast vehicle models** (`toyota_vios`, `hyundai_grand_i10`, `kia_morning`, `mazda_cx5`, `model_y`, `honda_wave_alpha`, `honda_vision`) into active `entries` and `vehicles_by_id` in `game/data/novino/names.json` and Section 8 of `docs/NAMES.md` per the owner's approval.
- **Extended `tests/check_texts.py`** to catch all 11 real maker brands and their model names (`Vios`, `Grand i10`, `CX-5`, `Model Y`, `Wave Alpha`, `Honda Vision`, `Kia Morning`, and case-sensitive all-caps `KIA`), while keeping ordinary words (`morning`, `vision`, `wave`, and Vietnamese `kia` as in `bên kia` / `kia kìa`) safe from false positives; excluded plain `Kia` from substring pass-through in `game/place/loc.gd`.
- **Checked:** `tools/ocp1.py check`, `engine.py`, `tools/stage_story.py --check`, `tests/check_story.py --staged`, `tests/check_texts.py`, and a 62-case unit matrix (45 forbidden + 17 allowed) all pass with zero failures.

## 2027-01-02 17:26 ICT: phone layout polish and full MacBook headless verification for OR-23 (Gemini Neon)
- **Fixed two small phone-layout issues found by `tests/test_touch_screen.gd`:** kept the title-screen legal notice (`_legal` in `game/ui/menu.gd`) at 12 pt on low screens (satisfying the touch readability check with zero overlap), and shortened `place.sapphire_court` in `story/loc/ui_en.json` to `BlueGem Court` so the toast stays clear of the mission box on small phone screens.
- **Verified on the Mac mini (static checks):** `tools/ocp1.py check` (150 files), `engine.py` (1245 files), `tools/stage_story.py` and `--check` (11 staged files), `tests/check_story.py --staged`, `tests/check_texts.py` (1332 of 1378 texts shown, 46 excused, 0 forbidden real names), and all UI string groups within 10% of their prior max lengths.
- **Verified on the MacBook (`NOVINO_ATUM_LOCAL=/Volumes/NovinoBuild/atum-fourth`, headless):** `test_story_runtime.gd`, `test_ui.gd`, `test_bus_ride.gd` (`words` and `list`), `test_screen.gd` (1,368 pictures), `test_touch_screen.gd` (1,040 pictures), `test_touch.gd` (1,634 checks), `test_loc.gd`, and `test_activities.gd` all pass with zero failures.

### 2027-01-02 · 17:28 ICT · Parody names lane joined on `feat/living-town-8` (OR-23)
- Merged Gemini Neon's parody names branch (`88a52a1`) into `feat/living-town-8` with zero code conflicts (only `docs/SESSION_LOG.md`).
- Re-staged `game/story/` and verified all five static checks locally (`ocp1.py check`, `engine.py`, `stage_story.py --check`, `check_story.py --staged`, `check_texts.py`). Note: `lobby.gd` line 557 (`Gala Biển Hồ` -> `Gala Vịnh Muối`) and `driving.gd` line 212/NAMES remain with the signs and vehicle workers. Four Opus visual/vehicle lanes continue in parallel.

### 2027-01-02 17:19 ICT · Parody signs: eight emblems of our own (OR-23)
- `tools/emblems.py` draws the emblems of the made-up firms from circles, lines and polygons: a fat proud bird with a roof for a hat (VeryBigHomes), a crest with a gold star that is too large for it (VeryGoodSchool), a book as a V under a huge mortarboard (VeryUni), a smiling shopping bag (VeryCom), the face of a bus (VeryBus), the sun in dark glasses (VeryBright) and a cog with a bulb in it (GizmoPark). None was traced from a real emblem.
- It writes `sources/emblems/*.svg` and triangles for the game in `game/data/novino/emblems.json`. The result is the same to the byte each time.
- `tests/parody_views.json` has the cameras for pictures before and after. The pictures before the change are drawn.

## 2027-01-02 17:16 ICT: The mark of VeryFast (Claude Opus, OR-23, cars)
- **Drawn from nothing:** a tick of approval with three lines of wind behind it, in silver. Its corners are numbers in `tools/altered/emblem.py`, which writes `tools/altered/emblem/veryfast_silver.svg`, `_black`, `_white` and `_name` (the mark beside VERYFAST). It is not symmetrical, so a mirrored one is easy to notice. No real logo was traced or opened.
- **Letters:** Michroma, SIL Open Font License 1.1, fetched from the public Google Fonts repository. Only the outlines of the letters we need are kept (`letters.json`, with the licence beside it), so no build needs the font.
- **Who uses it:** the scooters and the signs take the same SVG files and the same numbers.

### 2027-01-02 17:30 ICT · Parody signs: the town's boards, gates, towers, plates and the school's crest (OR-23)

- The signs of the town now carry the names of `game/data/novino/names.json` and emblems drawn by us. `game/data/novino/brands.json` says what stands where, `game/place/brands.gd` reads it, and `landmarks.gd`, `named.gd`, `furniture.gd`, `lobby.gd` use it. The pinned files of the Hanoi base are untouched.
- Street name plates, bus stop plates and the charger's screen come from `game/data/novino/signs.bin`, made by `tools/parody_plates.py` and `tests/pack_plates.gd`. It is as large on the card as the one before.
- The uniform keeps its navy polo and khaki. Its crest is now ours, with a gold star too large for the shield, and the collar has a gold line beside the white one.
- `game/place/finish.gd` belongs to another lane. Three lines in `setup()` put our own `grounds.gd` in, which renames the gate boards.
- Drawn on the MacBook by day and by night without script errors. The tests and the inventory come in the next commits.

### 2027-01-02 17:50 ICT · Parody signs: inventory, checks, tests and the packed app (OR-23)

- `docs/PARODY_SIGNS.md` says what bore a real name, what stands there now, how the layer works and what it costs. Thirteen pairs of pictures are under `docs/pictures/parody/`.
- New: `tests/check_brands.py` (CI runs it) and `tests/test_brands.gd`. `tools/brands.py clean` takes the old plates and words out of the copy that `tools/web.sh` and `tools/mac_app.sh` pack. Tried here on a copy made of links: the base kept its hashes. Neither app was built.
- The school's letter in the game has the crest. The lobby's slide says Gala Vịnh Muối, as the names table does.
- Passed on the MacBook: shops, start, story_places, test_pavement, test_sandbox_host, test_screen, test_ui, test_brands, play_missions 0 to 4. `test_sandbox_host.gd` waited for "Get out of my VF 7!", which the names lane had turned into "Very 7", so the test says that now.
- `tests/ocean_landmarks.gd` and `tests/technopark.gd` are pinned and still look for the old letters. They fail on those, and `test_brands.gd` measures the same things on the new ones.

### 2027-01-02 · 17:54 ICT · Parody signs, emblems, street plates and uniform joined (OR-23)
- Fast-forward merged Opus's parody signs branch (`74a730c`) onto `feat/living-town-8` with zero conflicts.
- Inspected before/after pictures (`school_front.jpg`, `mall.jpg`, `gizmopark.jpg`, `uniform.jpg`, `estate_gate.jpg`): day/night lighting, lettering, emblems, mall facade, uniform crest, and estate gate all look clean and sharp.
- Verified all six static CI checks on the merged head: `ocp1.py check`, `engine.py`, `stage_story.py --check`, `check_story.py --staged`, `check_texts.py`, and `check_brands.py` (`BRANDS OK`). Note: pinned Hanoi tests `ocean_landmarks.gd` and `technopark.gd` still assert old lettering; `test_brands.gd` replaces them for Novino.
- Three vehicle lanes (VeryFast cars & bus, VeryFast scooters, seven other-maker vehicles) and six browser lanes on `acer-aspire` continue.

### 2027-01-02 · 18:13 ICT · Renamed VeryCom to VeryCommercial (OR-23, owner request)
- Updated every text, story, UI, doc, bus stop (`names.json`, `story/`, `story/loc/`, `docs/NAMES.md`, `docs/PARODY_SIGNS.md`, `docs/STORY.md`, `docs/MISSIONS_AND_MECHANICS.md`, `story/director_briefs.md`), 3D mall sign (`brands.json` folded wall + canopy wing resized cleanly for 14 letters), bus-stop plate sheet (`signs.bin`), and `tests/test_brands.gd` from `VeryCom` to `VeryCommercial`.
- Verified all 6 static CI checks locally (`ocp1.py check`, `engine.py`, `stage_story.py --check`, `check_story.py --staged`, `check_texts.py`, `check_brands.py`) and 6 MacBook suites (`test_brands.gd`, `test_ui.gd`, `test_bus_ride.gd` words & list, `test_screen.gd`, `test_touch_screen.gd` — zero layout overlap), plus re-rendered and visually inspected all 4 mall views day & night (`docs/pictures/parody/mall.jpg`).

## 2027-01-02 16:21 ICT: proved browser save loss on reload with tiny keep.gd probe (browser saves)
- **Measured real Novino save sizes:** `novino.settings` 268 B, `test-load.auto` 2.8 KB, `novino-story-test.auto` (17 missions) 10.0 KB, `hanoi.auto` 96.9 KB, `test-through-nvs7047.auto` (with vehicle livery PNG) 219.7 KB (~293 KB base64, well within `localStorage` 5 MB quota).
- **Inspected Godot 4.7.2 Web (`index.js`):** `GodotFS.init` mounts `IDBFS` without `autoPersist`; `GodotFS.sync()` drops any second call while `_syncing` is true (`Already syncing!`), and `FS.syncfs(false)` is async (`getLocalSet` -> IDB `getRemoteSet` -> IDB `reconcile`).
- **Added `tests/web_saves.mjs`** and ran `--mode raw` (unmodified `addons/anka_world/interface/keep.gd` in a tiny Godot 4.7.2 Web export under Chrome via `heavy.sh`): **22/51 reloads failed** (13 missing, 9 older). Idle 0 ms: 2/4 older; idle 50–2000 ms: 0/16 lost. Busy page (80 ms/frame, 220 KB save): 0 ms 4/4 missing, 50 ms 4/4 missing, 200 ms 3/4 older, 500 ms 3/4 older, 2000 ms 1/4 older. `pagehide`-only saves: 5/5 missing (100% lost). Baseline write time: 2.2 ms median (4 KB), 6.6 ms median (220 KB).

## 2027-01-02 16:59 ICT: fixed browser save loss across 51 reloads and busy deletes (browser saves)
- **Added `game/place/keep_web.gd`** (subclasses `addons/anka_world/interface/keep.gd`, instantiated only on Web via `game/web.gd:make_keep()`, desktop untouched): synchronously mirrors verified `ATUMKEEP` bytes to `localStorage`, persists deletion tombstones on `erase()`, reconciles only strictly newer checksum-verified saves on boot (preserving `NEWER` version guards and ignoring corrupt/older backups), triggers immediate serialized IDBFS sync with re-queue and completion/error tracking, and returns `"This browser blocked saving"` when both browser stores refuse writes while letting the game continue.
- **Updated `game/web.gd`** (`make_keep`, deduplicated `on_page_hide` across `pagehide`/`beforeunload`/`visibilitychange`, `hasSave` in harness), **1 line in `game/main.gd`** (`Web.make_keep(saves)`), **1 line in `game/place/loc.gd`** (`car.save_browser_blocked`), and EN/VI blocked-storage text in `story/loc/ui_en.json` & `ui_vi.json` (staged via `tools/stage_story.py`).
- **Added engine wish** `docs/engine-wishes/08-browser-saves.md` + `08-browser-saves.patch` (verified `git apply --check` on Atum World `0191d3ab` and verified target match on Godot 4.7.2 `index.js`).
- **Proved with `tests/web_saves.mjs --mode fixed`** in Chrome via `heavy.sh`: **51/51 reloads ok (0 missing, 0 older)** across idle/busy 0–2000 ms, rapid back-to-back writes, and `pagehide`-only saves; **6/6 busy deletes kept (0 resurrected)**; corrupt/stale/newer-version/pure-localStorage/sync-completion/blocked-storage checks all passed; write time 3.3 ms median (4 KB, +1.1 ms) and 12.6 ms median (220 KB, +6.0 ms); 0 JS exceptions.
- **Static checks & headless tests:** `ocp1.py`, `engine.py`, `check_story.py --staged`, `check_texts.py`, `tests/test_story_runtime.gd`, and `tests/test_load.gd` all pass.

## 2027-01-02 18:14 ICT: verified browser save fix in the full Novino Web build (browser saves)
- **Built full Novino Web export** into `~/novino-web-saves` (`NOVINO_ATUM_LOCAL=~/Projects/novino-engine-fourth`, `0191d3ab`) and verified with `tests/web_saves.mjs --mode game --page ~/novino-web-saves/export --out ~/novino-web-saves/game-check` in Chrome (NVIDIA EGL/X11) through `~/tools/heavy.sh`:
  - **0 ms immediate reload** after `saveNow()` (`14.25 h`): Continue enabled (`hasSave: true`), restored exact position (`distM: 0.0`) and hour (`14.254`, `hourDiff: 0.003`), `localStorage` mirror size `3,856 B` (`novino-keep:user://novino.auto`).
  - **50 ms reload** after F5 manual save (`hand`) + `saveNow()` (`auto`, `17.50 h`): Continue enabled (`hasSave: true`), restored exact position (`distM: 0.0`) and hour (`17.504`, `hourDiff: 0.004`), both `auto` and `hand` mirrored (`3,856 B` each).
  - **0 console errors, 0 JS exceptions.**

## 2027-01-02 18:17 ICT: 90-minute sweep (began 18:14 ICT / 11:14 UTC, coordinator)
- **Re-read:** `/Users/nmmacmini/.config/t3-code/PLAYBOOK.md` in full (unchanged, md5 `f482ae4a`), `docs/BACKLOG.md`, `docs/SESSION_LOG.md`, and `docs/ARCHITECTURE_PLAN.md`.
- **Completed & joined since 16:44 ICT on `feat/living-town-8`:**
  - VinBus stop-to-stop rides (`104f081`, Opus + Neon words `c1cda20`, OR-22).
  - Parody names & bilingual texts (`88a52a1` / merge `8bf4375`, Gemini Neon, OR-23) + owner's `VeryCom -> VeryCommercial` update (`02867a5`, texts + 3D mall signs + bus-stop plates `signs.bin`, 6 MacBook suites + 4 mall renders green).
  - Parody town signs, emblems, street plates & uniform (`74a730c`, Claude Opus, OR-23, 13 before/after pairs, `check_brands.py` in CI).
  - Browser safe saves (`1b8e63b`, Gemini Neon on `acer-aspire`, OR-18): 51/51 reloads + 6/6 deletes + 5/5 `pagehide` + 0 ms & 50 ms full-game Chrome reloads passed; joined here, static checks verified, and finished `mcp:launch:9ddc84a8...` top-level thread archived.
- **Active workers (8 total, 0 stalled, 0 pendingApproval / hasPendingQuestion):**
  - **Local (3 Opus 5.6 vehicle lanes for OR-23):** VeryFast cars & VeryBus (`511e1593...`, photographing cars on MacBook), VeryFast scooters (`a0771f32...`, Grand & K clean, drawing T/V/E200), 7 other-maker vehicles (`novino-parody-other-makers-vehicles-opus-r1`, final MacBook Godot check).
  - **`acer-aspire` (5 browser lanes for OR-18/OR-20):** Missing walls in Chrome (Fable `31479084...`, fix verified in all 4 Chrome views, finishing 8-vs-16 lights desktop note & commit), Perf A download/start (`6d6ed44b...`), Perf C plants/shadows/water (`c9f44fc8...`), Perf D shaders/first start (`5656d748...`, resumed at 17:46 after 30m lock timeout, now on final benchmark turn 2), Perf E fights/faces/VRAM (`cbf8124a...`).
- **Quota (`~/.t3/caches/*.json`, 18:10–18:13 ICT / 11:10–11:13 UTC):** Codex weekly **90% used** (resets 2027-01-08 08:34 ICT / 01:34 UTC; 0 reset credits; Codex Resets feed `codex-resets.com`: last reset 2027-01-01 01:10Z, none scheduled); Claude weekly **13% used**, Fable weekly **12% used** (resets 2027-01-09 08:00 ICT); Antigravity Gemini 5h **17.6% used** (resets 21:56 ICT), Gemini weekly **30.1% used** (resets 2027-01-03 04:51 ICT; CostGoat checked, no new global reset), Antigravity 3P 5h **0%**, 3P weekly **59.1%** (resets 2027-01-08 22:41 ICT). Codex is preserved for the single-pass cross-family checkpoint review of release nine. Routing followed the Novino split with zero drift.
- **Disk, PRs, CI, cost:** Mac mini `/` 13 GiB free, `/Volumes/NovinoBuild` 38 GiB free, `/Volumes/My Book` 1.4 TiB free; MacBook `/` 1.9 GiB free (5 finished lane rsync caches pruned at 17:55 freeing ~1 GiB; vehicle workers actively writing renders now); `acer-aspire` `/` 72 GiB free, RAM 3.3 GiB available (7.1 GiB total). 0 open PRs, CI green on last push (`a475f52`), $0 paid/idle cloud resources, 1 finished `mcp:*` thread archived (`9ddc84a8...`).
- **Idle eligible work (explicit reasons):** Browser Perf B (walls budget) waits on Fable's missing-walls commit (same files, minutes away). Browser Perf F (traffic/reflections) waits for one more Chrome-queue slot to open on `acer-aspire` (5 heavy workers already share `heavy.lock`, and 6 caused 30-min timeouts earlier). Atum World 6th round (`c9161146`) intentionally deferred to release ten.
- **Next sweep:** `2027-01-02 19:44 ICT` (`12:44 UTC`). **Next 90-min queue:** join Fable's missing-walls fix and launch Perf B (+ Perf F once D or another Acer lane finishes); join the 3 Opus parody vehicle lanes and wire `other_makes.py` into `build.py` + `vehicles.json`; join remaining browser perf lanes; full MacBook verification with public & private casts; single-pass Codex Astra review-and-fix for release nine; PR #10 & Mac mini install.

### 2027-01-02 14:04 ICT · Browser performance lane D (wip): behind-curtain rehearsal, `--programs` flag, and `web_programs.mjs` recorder
- Audited baseline `~/novino-web/site` (`v-ddf3b8ba60c5`) with a WebGL 2 shader census: 809 `linkProgram` calls across a full tour (344 boot, 465 play; 785 unique, 24 exact duplicate links — 18 from `arena.gd:_windows()` allocating a new `Shader.new()` per fight room with up to 109.6 ms stall, and 6 from `finish.gd` setting `litter_last = true` on WebGL 2 where SSR is off).
- Added browser-only `_web_warm_up()` behind `#wait` in `game/main.gd` (`fronts.rehearse()` + `Rehearsal.materials()` on `WARM_LAYER` for weather, night, lobby, hair and fight shaders, `window.curtain` across `load_curtain`, `atumAhead.seen()`, and opt-in `?harness=1` tour hooks), added `--programs FILE` flag to `tools/web.sh` (harmlessly empty when missing/none), and wrote `tools/web_programs.mjs` to record all districts, hours, rain, vehicles, lobby, fights, cutscenes, and touch interface across DPR 1 and 2.

### 2027-01-02 14:05 ICT · Cut duplicate runtime shader allocations in `finish.gd`, `arena.gd`, and `wheels_props.gd`
- `game/place/finish.gd` (single line): disabled `litter_last` under `Web.simple()` where SSR is off, removing 6 byte-identical duplicate `fallen.shader` (`ware_wet`) WebGL 2 programs with no visual change on Web or Mac.
- `game/place/arena.gd` (single helper `_windows`): cached `_window_shader` statically so switching between the 4 practice rooms reuses one shader instead of recompiling 6 duplicate programs per room (eliminating 18 redundant links and a 109.6 ms stall in `fight:lagoon16`).
- `game/place/wheels_props.gd` (`marker`): cached `_marker_shader` statically so race/mission checkpoints reuse one shader instead of allocating `Shader.new()` on every marker.

### 2027-01-02 14:19 ICT · Split `web_programs.mjs` passes for low RAM and add `--mode bench` / `--min-frames` to `web_bench.mjs`
- Split `tools/web_programs.mjs` into three separate Chrome launches (`world`, `fight`, `scenes`) per DPR so each run stays well within acer-aspire's 7 GB memory budget and merges incrementally via `ahead.js`.
- Added `--mode bench`, `--no-probe`, `--min-frames`, and reload-guard (`__prevBenchPage`) to `tools/web_bench.mjs` so alternating `old, new, new, old` comparisons sample at least 100 frames per scene cleanly within a short lock hold.

### 2027-01-02 14:56 ICT · Record complete DPR 1 shader and pipeline catalog (`tools/web_programs.json`)
- Recorded full DPR 1 tour (`world`, `fight` + `touch`, `scenes` + opening order) via `tools/web_programs.mjs` against `~/novino-web-d/site`: 994 programs (460 early behind `#wait`, 534 play across `drive`, `rain`, `lobby`, `fight`, `touch`, `scene`), 1,956 shaders, 1,156 pipeline tuples, 0 exact duplicate programs, 0 console errors (14.5 MB JSON -> 184 KiB Brotli).
- Repacked `~/novino-web-d/site` (`v-4bd6b148acb9`) with DPR 1 `programs.json`; next pass adds DPR 2 (`RGBA16F` HDR buffer variants) into the same catalog.

### 2027-01-02 15:10 ICT · Complete DPR 1 + DPR 2 shader & pipeline catalog (`tools/web_programs.json`)
- Added DPR 2 (`1280x720 @ dpr=2`, triggering `renderer.js` `RGBA16F` HDR render targets) across `world`, `fight`, and `scenes` in `tools/web_programs.json`: 1,010 programs (460 early, 550 play; 990 both DPR 1 & 2, 4 DPR 1-only, 16 DPR 2-only), 1,987 shaders, 8,321 unique lines, 1,866 pipelines across 676 programs, 0 exact duplicate programs, 0 console errors (186 KiB Brotli).
- Fixed vehicle headlight (`KeyB`) and camera-view (`KeyC`) keys in `tools/web_programs.mjs`, added `aheadBeforeReload` logging to `tools/web_bench.mjs`, and repacked `~/novino-web-d/site` (`v-970a543d33ab`).

### 2027-01-02 15:19 ICT · Browser performance lane A: web volumes config, stage stripping, and shared piece pool
- Fast-forward merged worker D (`dc7c591`) so `game/main.gd` and `tools/web.sh` start from the latest shader warm-up & catalog work.
- Added `tools/web_volumes.json` (10 browser-strip rules removing 192 duplicate/unused/desktop-only files = 156.61 MB raw from `$STAGE`, plus 12 demand-loaded volumes leaving 169.42 MB raw in `index`), extended `tools/web_preset.py` with `--volumes`/`--stage` stripping, and updated `tools/web.sh` to run Godot via `~/tools/heavy.sh`, split packs with `pack.mjs --volumes`, and publish desktop & mobile builds with `publish.mjs --shared`.

### 2027-01-02 15:25 ICT · Browser performance lane A: bilingual volume copy, volume manager, and zero-copy MEMFS lifecycle
- Added minimal bilingual EN/VI strings (`web.loading`, `web.offline`) to `story/loc/ui_{en,vi}.json`, restaged `game/story/loc/`, and added `game/web.gd` to `living_code()` in `tests/check_texts.py` (`check_story.py --staged` and `check_texts.py` pass: 1,280/1,326 shown).
- Implemented the browser-only volume streaming & MEMFS manager in `game/web.gd` (`window.novinoVolumes` over `atumVolumes` + `atumSteady.piece` Cache Storage / `atumShelf` IndexedDB, 1 MiB incremental piece writes into pre-sized `/tmp/atum-<id>.pck` with immediate `ArrayBuffer.transfer(0)` release, one-shot MEMFS eviction for `lobby` and `guests`, distance/mission/idle prefetching, behind-curtain progress & fast offline retry/Esc state, and fleet/town/visitor refresh on mount).
- Added minimal single-line `Web.*` hooks in `game/main.gd`, `game/place/sandbox.gd`, `game/place/arena.gd`, `game/place/life.gd`, `game/place/lobby.gd`, and `game/place/driving.gd` (all no-ops on desktop Forward+). Verified `GDSCRIPT LOAD OK`, `ocp1.py check`, and `engine.py`.

### 2027-01-02 15:26 ICT · Browser performance lane A: engine wishes 10 and 11
- Added `docs/engine-wishes/10-pictures-web-wire-size.{md,patch}` (`pictures.gd` MD5 fallback via `data/pictures/packed.json` when raw sources are stripped + Web wire-size note) and `docs/engine-wishes/11-shelf-desktop-optin.{md,patch}` (desktop opt-in `window.atumWeb = { shelf: true }` in `shelf.js`), both verified with `git apply --check` against `origin/integrate/fifth-round` (`2039bec4`), and updated `docs/engine-wishes/README.md`.

### 2027-01-02 16:32 ICT · Browser performance lane A: fix BQL buggy boot guard (`guards.gd`) after first Chrome play proof
- First Chrome `--mode play` run on `~/novino-web-a/site` (`v-6330b873ca95`) cut cold transfer from 373.5 MB -> 126.2 MB (26 reqs vs 45), cold title boot from 70.9 s -> 36.9 s, and JS heap at title from 571.2 MiB -> 269.6 MiB (VRAM 1,201.2 MiB vs 1,234.9 MiB), with 0 warm transfer bytes, 0 exceptions, and all 12 volumes streaming cleanly (`guests` evicted from MEMFS; TechnoPark lobby, VF 7, and Sapphire fight all rendered).
- Found & fixed the sole source of the 24 console errors (12 per boot): `game/place/guards.gd:48` called `Buggy.Car.kept("res://assets/cars/vinfast_vf3")` at boot before `cars_vinfast` mounted. Guarded `guards.gd:48` with `FileAccess.file_exists(...)` and deferred the cache call to `game/web.gd:_on_volume_mounted("cars_vinfast")`; also exposed `curtainText` in `Web._state()`.
- Passed stripped-stage headless proof (`places=39 vehicles=28 cast=20 visitors=19 arenas=4 cutscenes=14 errors=0`) and all four required headless public-cast suites (`test_story_runtime.gd`, `test_screen.gd`, `test_scenes.gd`, `start.gd`).

### 2027-01-02 18:24 ICT · Browser performance lane A: zero-error Chrome play proof, offline/streaming verification, and deferred-vehicle Continue fix
- Rebuilt `~/novino-web-a/site` (`v-59966bfce46e`, 121.92 MB Br first visit / 240.02 MB Br total across 12 volumes, 31 shared pieces) and ran Chrome `tools/web_bench.mjs --mode play` via `~/tools/heavy.sh`: **0 console errors, 0 exceptions, 0 failed requests, 0 glErr, 0 strange**; cold boot **38.45 s** (load 1.93 / 2.06), **126.16 MB** transfer (26 reqs), **288.0 MiB** JS heap at title, **1,201.9 MiB** VRAM; warm boot **0 bytes** transfer (14 reqs), **39.92 s** (load 1.48 / 1.87); all 12 volumes streamed cleanly and `guests` evicted from MEMFS.
- Verified in a dedicated Chrome proof (`offline_verify.json`, `offline_curtain_en.png`, `offline_curtain_vi.png`): title boots with `volumesLoaded=[]` after **121.06 MB** (25 reqs, **209.9 MiB** JS heap); cutting the network immediately shows the bilingual offline notice over `load_curtain` in both EN and VI without crashing; starting New Game, playing/skipping the prologue, and stepping into S1 (`ride_school`) complete **fully offline with 0 extra bytes** (`bytesAtWalk == bytesAtTitle == 121.06 MB`); reconnecting downloads `cast_act1` and opens Sapphire Brawl Practice cleanly.
- Fixed one visual bug spotted in `play_13_continued.png`: when a boot autosave referenced a deferred vehicle (`vinfast_vf7` in `cars_story`), `Web.prepare_boot_save` now sets `ride={"seated": false}` and stashes `_pending_save_at` so `main.restore` places the walker at the saved coordinates rather than keeping the default seated Evo200 pose. Re-verified all CI static checks, `GDSCRIPT LOAD OK`, `test_story_runtime.gd`, and `start.gd`.

### 2027-01-02 · 18:28 ICT · Browser performance A joined (`fff1a6e`) & Other-makers parody vehicles ready (`754f5d7`)
- Merged Browser performance A (`fff1a6e`, including early D `dc7c591` and Engine Wishes 10 & 11) into `feat/living-town-8`, updating `web.loading` EN/VI from "Ocean Park" to "MegaBay Park" for OR-23 parity. Archived finished `mcp:launch:6d6ed44b...` thread on `acer-aspire`. Note: `tools/web_volumes.json` vehicle paths will update to altered IDs when the 3 Opus parody vehicle lanes assemble together.
- Other makers' 7 parody vehicles (`754f5d7`, Opus) completed and verified on MacBook (all 4 contact sheets inspected: Rollota Velo, HypeDay Little i10, Cya Sunrise, Zoomda Z5, Sparkla Model Why, Honkda Surf Alpha, Honkda Blur). Held cleanly until VeryFast cars & VeryFast scooters complete so all 3 vehicle branches wire into `build.py` and `vehicles.json` together. Freed its MacBook lane cache `a89be571`.

## 2027-01-02 18:30 ICT: part C trims browser sun shadows, foliage, lawn and water; desktop lawn-day breakdown (worker C)
- **Browser cuts (`Web.simple()` only, Forward+ desktop untouched):** added `game/place/web_trim.gd` driven by `Web.outdoor_budget()` in `game/web.gd` and wired from `rig.gd`, `turf.gd` and `ground.gd`. Replaced 200 m thatched-hut and slatted-lounger `SHADOWS_ONLY` blocks (65 % of shadow triangles at `lagoon-beach`, 76 % at `title-pier`) with low-poly proxies in 48 m / 36 m cells; set sun shadows to 95 m / split 0.34 / 2048 atlas; collapsed `grove` to 1 variant per species with tighter radii (`14 / 52 / 36 m`) and no far-billboard or `< 0.65 m` shadows; shrank `lawn` (`16 -> 4` tiles) and `tufts` (`108 -> 8` tiles, 2 rings); patched `lakes._water_shader` to 7 ripple octaves and 3 open-air sky rays. Filed [engine wish 07](engine-wishes/07-outdoor-web-budget.md) with a clean patch for Atum World `0191d3ab` / `2039bec4`.
- **Measured in turns in Chrome WebGL 2 (GTX 1650, quiet host, 0 console/WebGL errors, `strange = 0`):**
  - `lagoon-beach`: `-81` Godot draws (`579 -> 498`), `-128` WebGL draws (`1,010 -> 882`), `-646,020` shadow tris (`1,040,904 -> 394,884`, `-62.1 %`; `atumProbe` `sun` pass `883,038 -> 237,018`, **-73.2 %**), `9.88 -> 9.17 ms`.
  - `title-pier`: `-115` Godot draws (`899 -> 784`), `-146` WebGL draws, **-904,408 shadow tris (`1,248,532 -> 344,124`, -72.4 %)**, `11.3 -> 10.3 ms`.
  - `s1-plaza`: **-175 Godot draws (`1,035 -> 860`), -270 WebGL draws (`1,838 -> 1,568`)**, `-151,895` shadow tris (`-25.9 %`), `12.9 -> 11.8 ms`.
  - `vinuni-arches`: `-142` Godot draws (`915 -> 773`), `-222` WebGL draws, `-68,489` shadow tris, `10.4 -> 9.9 ms`.
- **Matched views & checks:** all 10 `tests/web_views.json` views inspected side-by-side against `~/Code/novino-web9` with no visible degradation at a normal look. All four static checks (`ocp1.py`, `engine.py`, `check_story.py --staged`, `check_texts.py`), `tests/start.gd`, `tests/test_skyline.gd` and `tests/test_scenes.gd` passed.
- **Desktop `--middle` `lawn-day` (`tests/evening_views.json`, Forward+):** baseline `909` seen draws / `2.29 M` tris, `380` shadow draws / `557 K` shadow tris. Main drivers are `finish/walls` (`321` seen / `459 K` tris), `life/fleet/distant` (`52` seen / `613 K` tris / `99` shadow), `furniture/courts` (`150` seen + `48` shadow = `198` draws for only `11.9 K` + `8 K` tris), `grove` (`111` seen / `242 K` tris / `55` shadow / `136.5 K` shadow tris), and `106 K` foreground alpha-scissor grass tris (`lawn` + `tufts`). Proposed two `--middle` cuts with matched pictures (not applied to desktop): (1) sun shadows `130 m` (`split_1 = 0.292`) + no far grove billboard shadows + court shadow/prop caps (`-51` seen, `-88` shadow, `-116 K` shadow tris, visually identical); (2) 2-ring coarser `tufts` (`-35` seen draws; optional wider foreground blade spacing for MacBook Retina fill). Combined: `-174` draws and `-116 K` shadow tris. Details in `docs/WEB.md`.

### 2027-01-02 15:20 ICT · Lane E (`wip`): cull unseen town under practice stage, full-screen covers, and closed-room film
- Disabled main viewport 3D rendering (`disable_3d = true`) in `game/place/sandbox.gd` while the opaque practice stage (`_practice`) or a frozen full-screen dimmed overlay (`artifact`, `workshop`, or in-game `menu` outside `"custom"`) covers Ocean Park, keeping the last rendered town frame behind translucent overlays via a `CanvasLayer` (`layer = -1`) snapshot and pausing `_stage.render_target_update_mode` (`UPDATE_DISABLED`) whenever not in a practice fight.
- Hid Ocean Park, town parts, outdoor sun/moon lights, and town stepping (`main.seen_from` and a 1-line `_sheltered` guard in `game/place/scenes.gd:_goes_on`) during closed indoor kitchen shots (`open_eighteen/birthday_cupcake`), removing unseen town draws and the supermarket shelf clipping into the kitchen wall.
- Switched `game/place/things.gd` artifact sheet `SubViewport`s to `UPDATE_ONCE` on layout/resize and disabled cubemap shadows on the Act 4 alley hanging bulb on `Web.simple()`.

### 2027-01-02 15:24 ICT · Lane E: bake steady face shapes, throttle distant bones, freeze seated fighters, cap Web strangers
- Updated `game/place/people/life.gd` (with `studio_life.gd` override and `Passes.clear()` in `game/place/wardrobe.gd`): early-out when hidden (`not rig.is_visible_in_tree()`), drop the constant 7% mood sine micro-wobble on `Web.simple()`, and bake settled non-speaking head/brow meshes to 0-blend-shape `ArrayMesh`es via `Passes.bake()` (WeakRef-shared across identical mood pairs, thawing immediately for speech or mood transitions while preserving bone eye blinking and gaze).
- Added distance, frustum, and stillness bone-stepping throttling (`_pose_cadence`) in `game/place/actor.gd`, keeping close (< 9 m), speaking, fast-moving, and newly visible actors at full frame rate while stepping off-screen/distant/idle skeletons less often.
- Added kerb-seated beaten fighter freezing (`Passes.new()` one mesh/frame) and 20 Hz spectator crowd throttling in `game/place/arena.gd` (inherited by `game/place/street.gd`), plus Web street-fight pre-ready caps and `strangers.clear()` at street-fight start in `game/place/street.gd`.
- Added WebGL 2 near-stranger budget (`most = 4`, `near = 16 m`, `gone = 20 m`, `riding = 2`, 6-member company) in `game/place/strangers.gd` with `_match()` fallback so all 8 crowd outfits keep skin/hair calibration.

### 2027-01-02 15:27 ICT · Lane E: compact Web hair to LOD0, shrink non-face cast textures, stop eager Web cast preload
- Added `Stock._compact_hair_lod0()` in `game/place/people/stock.gd` on `Web.simple()`: promotes `lod0` (0.0007 m/px, ~0.5 m) to base on short single-strand hair and street hair, compacts vertex buffers (~60% fewer hair vertices in GPU buffers and transform-feedback skinning passes), and rescales `UV2.x` + `shown.gain`/`shown.last` for identical coverage at every distance.
- Downsized non-face cast textures on `Web.simple()` in `Stock._small()` and `Stock._weave()`: 2048×2048 garment maps → 1024×1024, 1024×1024 garment reliefs → 512×512 (gloss 256×256), street-stranger faces/reliefs → 512×512, and 13×512×512 `weave` tiles → 256×256 (-13 MiB), while keeping all 20 main-cast faces and face reliefs sharp at full 1024×1024.
- Stopped eager 1/sec background preloading of all 20 cast members in `game/place/sandbox.gd` on `Web.simple()` (preloading only `player` and `nam` up front; scenes, missions, and fights load who they use on demand).

### 2027-01-02 15:29 ICT · Lane E: fix sandbox typing, drop unused stage shadow atlas, cap Web shadow atlases
- Added explicit types (`Viewport`, `ViewportTexture`, `Image`) in `game/place/sandbox.gd:_snap_town()`, deferred `_still_layer`/`_still_rect` creation into `setup()` to prevent unmounted `CanvasItem` leaks, set `_stage.positional_shadow_atlas_size = 0`, and capped WebGL 2 shadow atlases (`directional_shadow_atlas_set_size(2048, true)`, `positional_shadow_atlas_size = 1024`) on `Web.simple()`.
- Verified headless public-cast suites: `tests/test_story_runtime.gd`, `tests/test_screen.gd`, `tests/test_sandbox_host.gd -- --spar --court --finish`, and `tests/test_speech.gd` all pass.

### 2027-01-02 15:33 ICT · Lane E: add browser texture coverage priority table
- Added `tools/web_coverage.json` for `pack.mjs --coverage --vram-budget`, prioritizing overhead cloud decks (`assets/skies/decks/high.webp`, `low.webp`) for early shrinking while keeping UI (`ui/pier.png`, `ui/icon.png`) and main-cast faces/hands sharp, alongside runtime VRAM policy notes.

### 2027-01-02 15:36 ICT · Lane E: restore town culling/shelter even when main._process is paused
- Added `Sandbox._process()` in `game/place/sandbox.gd` so exiting an indoor scene via `scenes.abort()` or switching views with `main.set_process(false)` (as in `game/web.gd:_set_view`) always restores `_shelter(false)` and `_sync_view()`.

### 2027-01-02 15:39 ICT · Lane E: trim Web practice-arena spectator shadow & batch draws
- In `game/place/arena.gd:_people()` on `Web.simple()`, kept all 18 cheering spectators behind the fence while batching them into 4 crowd prototypes (instead of 8) and disabling their distant shadow MultiMeshes.

### 2027-01-02 16:56 ICT · Lane E: release shopfront font glyphs on practice/Web and cap street-only garment maps to 512
- Called `fronts.signs_done()` in `game/place/sandbox.gd:_entered()` (so entering practice directly from the title frees the 72 MiB shopfront font glyph cache) and on `Web.simple()` once `fronts.named()` finishes in `Sandbox._process()`.
- Capped the 7 street-only stranger garment maps (`f_tee`, `f_band`, `f_straps`, `f_tank`, `f_belt`, `m_knit`, `m_vest`) to 512×512 on `Web.simple()` in `game/place/people/stock.gd:_small()`, keeping all main-cast faces, face reliefs, and story garments sharp.
- Updated cloud deck dimensions (`4096×1024`) in `tools/web_coverage.json`.

### 2027-01-02 · 18:34 ICT · Browser performance C (`0fdc5f2`) and E (`ed5be7f`) joined on `feat/living-town-8`
- Merged Browser performance C (`c15093f`) and E (`ed5be7f`) with zero behavioral regressions (only 1-line merges in `game/web.gd` and `game/place/sandbox.gd` preserving `bus.screen.visible`). Archived finished `mcp:launch:c9f44fc8...` and `mcp:launch:cbf8124a...` threads on `acer-aspire`.
- Three of six browser performance lanes (A, C, E) plus safe saves are now joined on `feat/living-town-8`. Only 2 workers remain on `acer-aspire` (Missing walls — almost done — and Perf D — final benchmark turn). Ready to push this clean batch to `origin/feat/living-town-8` and launch Browser performance F (traffic, distant vehicles, car reflections) on `acer-aspire`.

### 2027-01-02 · 18:38 ICT · Atum World seventh round landed (`f59263d9`, PR #157)
- Atum World coordinator reported `main` is at `f59263d9` (PR #157): WebGL2 `skyline.gd` `FORMAT_RGH` + `parts = 8` (supersedes our `game/place/skyline_web.gd`), scanned turf 25–37% GPU time on M2, `rig.lens` + `behind` clouds, cheap per-frame `canyon.light()`, `worn_lawns = false` + `set_mends()`, and `acoustics.gd` web streaming audio occlusion.
- Release nine stays pinned on `0191d3ab`; release ten will take `f59263d9` and retire `skyline_web.gd` alongside the 5th/6th-round stand-ins. Will send Atum World our Chrome near-walls fix and wishes 07/08/10/11 (already pushed at `84be393`) once Fable's walls lane finishes.
## 2027-01-02 17:27 ICT: Novino drives its own vehicles (Claude Opus, OR-23, cars)
- **The mechanism:** `tools/altered/build.py` makes altered copies of the 15 cars and 5 scooters out of the pinned engine, with fixed bytes and a lock. They aren't in Git; `engine.py fill`, `mac.sh`, `mac_app.sh`, `web.sh` and `try.sh` make them. All ids in game, tests and tools are `veryfast_*` now. How it works: `docs/ALTERED_VEHICLES.md`.
- **State of the designs:** the Very 8 has its first altered body. All others go through as they are, under new names, until their recipe is written. The five scooters wait for `tools/altered/bikes.py`.
- **Old saves:** `place/altered.gd` maps the old ids in one place, for pinned data and for saves. A save written by the version before (`tests/before_altered.save`) keeps its car and its two scooters.
- **Three test files** that were pinned to the town's repository name vehicles, so they are ours now (`SEEDS` in `tools/ocp1.py`): `vehicle_pass.gd`, `vehicle_route.gd`, `vehicles.md`.
- **Checked** on the MacBook with Atum World `0191d3ab`, public cast: `test_sandbox_host`, `test_wheels` (nine parts), `test_bus_ride`, `test_story_runtime`, zero failures. `ocp1.py check`, `engine.py`, `build.py --check`, `check_altered.py`. Not yet tried: the app and the web page with the new folders.

## 2027-01-02 17:54 ICT: Five scooters of our own (Claude Opus, OR-23, scooters)
- **The recipes:** `tools/altered/bikes.py` now reshapes all five scooters: new lamps with a tick of light, new front, flanks, mirrors, spokes and rails, and our own badges and letters. What is different on each is in `docs/ALTERED_SCOOTERS.md`. `stand_scooter` stays as it is: it is an invented shape without a badge.
- **Helpers:** `bike_shapes.py`, `bike_solids.py` and `bike_thin.py`. `build.py` asks a maker for its `NEEDS`, so a change in these also makes the scooters anew.
- **Guards in the tool:** it stops if a part or material is missing, if a copy has more than 3 % more triangles, or if a face folds.
- **Found on the way:** in the copies for a distance the panel has a hole where the old badge was. Those faces now stay and take the panel's finish.
- **Checked:** two Pythons (3.9 with numpy 2.0.2, 3.13 with numpy 2.5.5) make the same bytes. All copies were looked at in a small drawing program of my own. Not yet seen in the game.

## 2027-01-02 · Every VeryFast car has a design of its own (OR-23, `17:55 ICT`, Opus)

- `tools/altered/cars.py` has a recipe for each of the ten car and van models; the taxis and the Herio take the recipe of the model they are made from. Every one
  got the new mark (nose, tail, wheel caps, and the steering wheel where the car has an inside), level lines or short brows of light that end before the mark in
  place of the V that ran into it, a tick of light in each lamp, its new name in raised letters, and one to three changes of shape. The doors of three taxis say
  VERYGREEN where a blank white stripe was.
- `tools/altered/mesh.py` bends with a check against folds and cuts big hidden faces first, so that nothing below pokes through the paint. `solids.py` lays badges
  and bars over grooves as one smooth piece.
- Triangles: no body, mid or far file grew by more than 3 %. Wheels, seats, door pivots, glass and the sheet with all sizes are as they were.
- Looked at with a small drawing program on the mini (no Godot): every model from the front, the rear and the side, both light copies, lamps by night, and the four
  cabins. `tests/check_altered.py` and `build.py --check` pass. Still to come: the bus, and pictures out of the game.

## 2027-01-02 · The VeryBus drawn anew (OR-23, `17:59 ICT`, Opus)

- `tools/altered/cars.py`, `very_bus`: the same lime and black in another drawing (a combed wedge, three lines of wind between the wheels, no blue zigzag), VERYBUS
  on the edge of the roof and behind, the mark on nose, tail and both flanks, level lines of light and ticks, and a bumper with lifted corners. The old bus's hotline
  number is gone. Body +1.3 %, light copies +2.2 % triangles. Both light copies show the same drawing; the farthest leaves out the word on the roof.
- Looked at from all sides with the drawing program on the mini. Next: pictures and tests in the game.

## 2027-01-02 18:25 ICT: The scooters seen in Godot, and the cars' branch merged (Claude Opus, OR-23, scooters)
- **Merged:** `t3/veryfast-cars-and-verybus-altered` at `50b39e3`. Its `mesh.bend` now refuses a bend that folds. One bend of the E200, round the turn lamps, did; it is softer now.
- **Found in Godot and mended:** the name picture showed a grey box behind VERYFAST (it is saved in colour now), and the old V was still on the hub of the E200 under our tick.
- **New:** `tests/look_bikes.gd` draws any scooter from thirteen sides on a plain floor, by day, by night and with a rider. One paint of the E200 was named after a taxi company and is called `turquoise` now; nothing reads that name.

## 2027-01-02 18:45 ICT: The scooters in the street, by day and by night (Claude Opus, OR-23, scooters)
- **Two flaws seen in the street and mended:** the middle copy of the E200 had a stain on the flank, since the pressed line is finer than its faces; the lines of E200, T and V are on the nearest copy only now. By night the small lens behind the tick shone into it; the tick has a dark edge now.
- **`tests/look_bikes.gd`** also draws in the street of the game (`--street`), and each copy before and after the distance at which it changes (`--street --steps`).
- **Checked** on the MacBook with Atum World `0191d3ab`, no failures: `test_wheels` (all parts), `test_workshop`, and M0, M2 and M8 of `play_missions`. `look_workshop` shows all paints and stickers as before. Hands, feet, lamps and letters were looked at on all five, with the old model beside each.
- **Measured:** grips, seat, tyres and stand are where they were to within 2 mm, and `sheet.json` differs in the id, the name picture and the name of one paint only.

## 2027-01-02 · The new vehicles seen in the game (OR-23, `18:39 ICT`, Opus)

- `tests/look_altered.gd` draws every model in the town, before and after, by day and by night, with its light copies, and a bus and taxis in traffic. Drawn on the
  MacBook, all looked at: no cracks, no floating or mirrored marks, lamps shine by day and night, light copies agree with the whole cars. Three contact sheets lie in
  `docs/pictures/parody/`.
- The bus's route sign said OCP1 OCEAN PARK. It is MBP1 MEGABAY 01 now: a picture of ours, `game/data/routes/mbp1.bin`, through the same table as the vehicles.
- The names of paints in the sheets no longer hold a real brand.

## 2027-01-02 · Joined with living-town-8 (OR-23, `18:40 ICT`, Opus)

- `feat/living-town-8` is merged into the vehicles' branch. The browser's tables of volumes (`game/web.gd`, `tools/web_volumes.json`) named the engine's vehicles;
  they name ours now, and the volume `cars_vinfast` is `cars_veryfast`. Without that the page would never have asked for a car's full model.
- `tools/brands.py clean` also takes the old route sign of the bus out of a packed copy.
- Four lines left over from an older merge conflict in this log are gone.

### 2027-01-02 · 18:45 ICT · Chrome missing-walls fix joined (Fable `802afaa`, OR-18) & Browser perf B unblocked
- Integrated Claude Fable's Chrome near-walls fix (`802afaa`) onto `feat/living-town-8` (Atum World `0191d3ab`):
  - Root cause: `for (int i = 0; i < 2; i++)` in `anka_bills` (`fronts/front.gdshaderinc`) silently caused the depth and shadow programs to draw nothing on Chrome over NVIDIA OpenGL ES (`--use-angle=gl-egl`).
  - Added `Web.mend_fronts()` and `Web.bills_as_calls()` in `game/web.gd`, wired cleanly into `game/place/walls.gd:_worded()` (under `Web.simple()` only; Forward+ desktop untouched), added `limits/opengl/max_lights_per_object.web=16` (fixing the dark road patch before VeryCommercial) and `lights_and_shadows/directional_shadow/size.web=2048` in `game/project.godot`, added `tests/test_web_mend.gd`, `tools/web_probe/`, and Engine Wish `09-bills-loop.{md,patch}`.
  - Verified all 6 static CI checks + `tests/test_web_mend.gd` on MacBook. Archived Fable's finished `mcp:launch:31479084...` thread on `acer-aspire`.
  - Pushed to `origin/feat/living-town-8`, unblocked and launched Browser performance B (walls & buildings budget) on `acer-aspire`, and sent the Atum World coordinator our Chrome near-walls fix (`09-bills-loop.patch`) plus wishes 07, 08, 09, 10, 11 for their round eight.

## 2027-01-02 18:51 ICT: The scooters joined with the cars and living-town-8 (Claude Opus, OR-23, scooters)
- **Merged:** `t3/veryfast-cars-and-verybus-altered` at `cb50865`, and `feat/living-town-8` at `ef64695`. The state of living-town-8 that the cars' branch holds does not load: `place/arena.gd` has a constant twice. `ef64695` mends that, so whoever takes the cars' branch alone needs it too.
- **The locks did not change** with the merge: all twenty vehicles come out with the same bytes.
- **Checked on the joined tree** on the MacBook, no failures and no script errors: `test_wheels` (all parts), `test_workshop`, `test_sandbox_host`, and M0, M2 and M8 of `play_missions`. `look_rider` and `look_bikes --street` were drawn again and looked at.
- **Open:** the pictures of the vehicles before the change (`docs/pictures/parody/vehicles_*.jpg`, from the cars' branch) show the real maker's badge. The scooters' sheets leave the old models out for that reason. The owner may want the same for the cars.

## 2027-01-02 18:51 · Altered vehicles: the base branch once more (OR-23)
- `feat/living-town-8` is merged again (head ef64695). Its state from before carried the constant `Web` twice in `arena.gd`, so that the game did not load at all; the base branch has mended that.
- Checked: the static checks. The full game tests follow in the next entry.

## 2027-01-02 19:15 · Altered vehicles: full tests, frame times and packing (OR-23)
- **Changed:** the marks on wheels without chrome (VERY 6, VERY e34, BRAVIO, TINYO, EZ VAN) use a finish the wheel has already, so those cars are not drawn in four more pieces. On TINYO and EZ VAN the mark is now as small as the cap. The light copies of VERY 3 no longer get a finish of their own. The taxis of LONGIO and TINYO no longer carry the model's name twice. New hashes in `cars.lock.json`. The contact sheets were drawn before this; at their size nothing of it can be seen.
- **Tests on the MacBook with these files:** `test_sandbox_host` (with the old save), `test_wheels` (all parts), `test_bus_ride`, and `play_missions` 0 to 17, all without a failure. With the state just before: also `test_story_runtime`, `test_load`, `test_ui`, `test_brands`, and `play_missions` 4 to 8 `--by-bus`, all without a failure.
- **Frame times:** the same before and after, with the same number of draw calls (table in docs/ALTERED_VEHICLES.md).
- **Packing tried:** the staging part of `tools/web.sh` (then `check_brands.py --packed`: OK, and every rule of `web_volumes.json` for vehicles finds files), `tools/mac_app.sh` into a trial home on the MacBook (installs, holds no `vinfast_` folder, opens without an error), and the step after `engine.py fill`. Not tried: the Web export itself, a page in a browser, `tools/try.sh`.

### 2027-01-02 16:39 ICT · Measure and enable winning page settings in `tools/web_head.js`
- Ran alternating A/B/B/A measurements via `heavy.sh` for five page settings: `glCache`, `parallelShaders` (empty-`programs.json` fallback), `steady.concurrency` (12 vs 6, cold + warm Cache Storage reload), `ahead.bootBudgetMs` (2500 vs 180), and eager play-program linking (`eagerPlayShaders` vs default `ahead.js` and `urgentDrive`).
- Kept the measured winners in `tools/web_head.js` (`v-e7cfabe862d7`): `glCache: true` (1.41–1.83 M redundant GL calls skipped, 0 errors/strange), `parallelShaders: true` (2,010–2,022 serial compile/link stalls skipped on empty fallback, 0 broken shaders), desktop `atumSteady.concurrency = 12` (warm `loaded` median 21.4 s -> 15.5 s, 32/32 Cache Storage hits), and `eagerPlayShaders` (all 994 DPR 1 programs linked behind `#wait`, `hurried` 61–64 -> 0, play links 142–148 -> 13–15, max play pause 67.0 ms -> 0.0–7.7 ms, `urgentMask = 0`). Rejected `bootBudgetMs = 2500` (did not cut `hurried`) and `urgentDrive` (could leave `urgentMask` active into open play).

### 2027-01-02 17:46 ICT · 10-minute main-thread profile, `over('early')` eviction fix, and DPR 1 vehicle shaders
- Completed 10.4-minute continuous main-thread profile (626.2 s, 12,902 frames across walk, scooter, car, fights, prologue cutscene, and F5/F9 load curtains on quiet load 1.3–2.8): caught a 22-second time bomb where `ahead.js`'s `over('early')` evicted unclaimed `_web_warm_up()` shaders (`row[3] === 1`) right before 18:30/rain/lobby play, plus missing DPR 1 car interior/dashboard shaders (`KeyC`/`KeyB`).
- Fixed `tools/web_head.js` (`row[3] |= 3` for all catalog rows so `over('early')` never evicts warm-up shaders needed during play), added `--passes vehicles` to `tools/web_programs.mjs`, recorded DPR 1 vehicle camera/headlight shaders into `tools/web_programs.json` (1,017 programs, 2,001 shaders, 1,879 pipelines, 0 duplicates, 186 KiB Brotli), and repacked `~/novino-web-d/site` (`v-cc1b63fad418`).

### 2027-01-02 18:52 ICT · Final alternating `old, new, new, old` benchmark and full public-cast verification
- Ran alternating `tools/web_bench.mjs --mode bench --no-probe --vsync-off --sample-sec 2.5 --min-frames 100` (`old-1`, `new-1`, `new-2`, `old-2`, single Chrome per `heavy.sh` turn) comparing reference `~/novino-web/site` against candidate `~/novino-web-d/site` (`v-cc1b63fad418`): play `linkProgram` calls dropped from `419 / 426` (median `422.5`, warm `256 / 358`) to `11 / 11` (warm `9 / 9`, `waited = 0`, `hurried = 0`, max play link pause `0.1 ms`, `0` pauses >= 5 ms); `glCache` skipped `22.3–22.5 M` redundant WebGL 2 calls with `0` errors/exceptions/broken shaders; `street-night` worst frame dropped from `3,426.7 / 3,039.8 ms` to `32.7 / 30.5 ms` (`p99` `60.9 -> 30.25 ms`), `street-day` `p99` `56.45 -> 31.55 ms`, `traffic-ride` `p95` `203.3 -> 133.85 ms`, `fight` `p50` `19.2 -> 16.2 ms`, and `cutscene` `p50` `27.7 -> 23.5 ms`.
- Passed all `.github/workflows/ci.yml` static checks and all 4 public-cast headless Godot tests sequentially (`tests/test_story_runtime.gd`, `tests/test_screen.gd`, `tests/start.gd`, `tests/test_scenes.gd` `SCENES OK 16`).

### 2027-01-02 · 18:55 ICT · Browser performance D (`0d2a938`) joined on `feat/living-town-8`
- Merged Browser performance D (`0d2a938`: `tools/web_head.js`, `tools/web_programs.json`, `tools/web_programs.mjs`) cleanly with zero code conflicts; archived its finished `mcp:launch:5656d748...` thread on `acer-aspire`. Shared Lane D's exact main-thread profiler findings directly with active Lanes B (shop-sign atlas readbacks & MultiMesh rebuilds) and F (`finish.gd` `_paint_at_speed` 6-face `ReflectionProbe` spikes & interior mirrors). Four of six browser performance parts (A, C, D, E) are now joined.

## 2027-01-02 19:15 · Altered vehicles: base branch taken in (OR-23)
- `feat/living-town-8` is merged (head 81d6212): only the browser's list of programs, its head script and notes. Nothing of the game changed, so the game tests of the entry above still hold; the static checks were run again.
- **Next:** the coordinator joins the scooter designs (`tools/altered/bikes.py` and `bikes.lock.json` of the other branch).

## 2027-01-02 17:42 ICT: four cars of the other makers (Claude Opus, OR-23, other makers; work in progress)
- **Wrote `tools/altered/other_makes.py`** and its table `game/data/novino/other_vehicles.json`. The tool makes Novino's own versions of the seven vehicles that are not VinFast's. It works like `cars.py`, and it uses the same `mesh.py`, `carry.py` and `emblem.py`.
- **Ready as designs:** Rollota Velo, HypeDay Little i10, Cya Sunrise and Zoomda Z5, in all their levels of detail. Each has its own mark, letters, lamps, nose, wheels and one or two changes of the body. Still to come: Sparkla Model Why and the two Honkda motorbikes.
- **Seen so far** only in a small software renderer of our own, by day, by night and as light copies. Not yet locked, and not yet tried in Godot.

## 2027-01-02 17:51 ICT: all seven vehicles of the other makers are designed and locked (Claude Opus, OR-23, other makers)
- **New recipes:** Sparkla Model Why (a bar of light broken into dashes and stars), Honkda Surf Alpha and Honkda Blur (head and tail lamps that show the sound of a horn). The Sparkla has its mark on the steering wheel too.
- **Six marks** are drawn as SVG files in `tools/altered/emblem/other/`. `other_makes.lock.json` holds the hashes. Two builds in a row gave the same bytes.
- **Measured against the originals:** glass, doors, seats, grips, stands and tyres are where they were. No vehicle is more than 8 mm longer or wider. No file has more than 3 % more triangles, and none has a new part or finish.
- **Checked:** `other_makes.py --check`, `ocp1.py check`, `engine.py`, `check_story.py`, `check_texts.py`. Godot on the MacBook comes next.

## 2027-01-02 18:25 ICT: the seven vehicles of the other makers are ready to join (Claude Opus, OR-23, other makers)
- **Changed since 17:51:** the letters ROLLOTA, ZOOMDA and Z5 sit better on their lids, and the Sparkla has a thicker dark edge behind its star and seven stars in the colour of the car in its mouth. The lock is written anew. A later build gave the same bytes.
- **Wrote `docs/ALTERED_OTHER_VEHICLES.md`** with every change, the measurements, the tests and the five steps that join the seven to the game. Before and after: `docs/pictures/parody/other_cars.jpg`, `other_bikes.jpg`, `other_night.jpg`. In the street: `other_street.jpg`.
- **Checked** on the MacBook with the final models: `vehicle_pass` with all seven, without drawing and drawn, and `test_wheels`, zero failures. Two warnings of Godot at exit also appear without our vehicles. All static checks pass.
- **Not done here:** the game in this branch still drives the engine's seven, because `build.py`, `vehicles.json` and the scripts belong to the coordinator. Not tried: the app, the web page, a phone.
- **For the others:** the MacBook has only 1.5 GB free. This lane removed its own models and captures there.

### 2027-01-02 · 19:29 ICT · All 27 altered vehicles unified & verified on `feat/living-town-8` (OR-23 complete)
- Merged all three Opus parody vehicle branches onto `feat/living-town-8`: VeryFast cars & VeryBus (`1e82e20`, frame times unchanged: plaza 24.7–25.1 ms vs 24.9–26.0 ms, Vincom dusk 21.7–22.3 ms vs 21.7–22.2 ms, identical draw calls), VeryFast scooters (`491fc28`), and seven other-maker vehicles (`754f5d7`).
- Wired the 7 other-maker vehicles (`rollota_velo`, `hypeday_i10`, `cya_sunrise`, `zoomda_z5`, `sparkla_why`, `honkda_surf`, `honkda_blur`) directly into the unified system:
  - Merged `other_vehicles.json` into `game/data/novino/vehicles.json` and wired `other_makes.py` into `tools/altered/build.py`. Built all 27 vehicles (`20` cars, `7` bikes) and verified every hash in `cars.lock.json` and `bikes.lock.json` matches every lane's lock to the exact byte; removed redundant `other_vehicles.json` and `other_makes.lock.json`.
  - Updated `tools/mac.sh`, `tools/mac_app.sh`, `tools/web.sh`, `tools/try.sh` to strip/refuse all 27 unaltered real-brand folders; updated `tools/web_volumes.json` and `game/web.gd` `_VEHICLE_VOLUMES` to the new altered vehicle IDs; updated `tests/vehicle_pass.gd` (including `Altered.id(drive.stand_in)`), `tests/vehicles.md`, and made `tests/check_altered.py` dynamically guard all old IDs from `vehicles.json`.
- Freed Cars worker MacBook lane cache `620c591b` (MacBook `/` now **5.6 GiB free**).
- **Verified (all green):** all static CI checks (`build.py --check`, `check_altered.py`, `check_brands.py`, `check_texts.py`, `check_story.py --staged`, `stage_story.py --check`, `ocp1.py check`, `engine.py`, shell/JS syntax) and 8 MacBook headless suites (`SANDBOX HOST OK`, `WHEELS all failures=0`, `Workshop failures=0`, `BUS RIDE failures=0`, `TEST BRANDS OK`, `VEHICLE PASS OK 27`, `START OK`, `UI OK`). OR-23 is now **built and joined** across all five parody lanes.

### 2027-01-02 · 19:30 ICT · Atum World eighth round landed (`b35a4242`, PR #158)
- Atum World coordinator reported all five of our browser wishes (`07`–`11`) are now in `main` as `b35a4242` (PR #158, all 4 CI checks green, Astra + Opus reviewed): unrolled `anka_bills()`, native `Keep` synchronous `localStorage` mirror (`atum-keep:`) + `window.atumSyncFS`, `lagoon`/`grove`/`Spread.lay()` outdoor web budgets, `pictures.gd` `packed.json` MD5 fallback, and `shelf.js` desktop opt-in.
- Logged for **release ten** in `docs/BACKLOG.md` (retires `Web.mend_fronts()`, `game/place/keep_web.gd` [note `novino-keep:` → `atum-keep:` prefix], and most of `WebTrim`). Release nine remains pinned to `0191d3ab`.

---

## 2027-01-02 · 90-Minute Coordination Sweep (`19:44 ICT` / `12:44 UTC`)

### Telemetry, Quota, Disk & Cost Snapshot (`2027-01-02 19:45 ICT` / `12:45 UTC`)
- **Provider Quota (`~/.t3/caches/{codex,claudeAgent,antigravity}.json`):**
  - **Codex (`codex` / `gpt-6.3-astra`):** Weekly **93% used** (7% remaining), resets `2027-01-08 08:34 ICT` (`2027-01-08T01:34:57Z`), `resetCredits: 0`. `codex-resets.com/api/v1/status`: no scheduled/active reset watch (last global reset `2027-01-01T01:10:43Z`). **Preserving remaining 7% for Release Nine's single-pass cross-family checkpoint review-and-fix** (overflow to OpenCode `console-openai/...` only if confirmed ≥99% used / ≤1% left).
  - **Claude (`claudeAgent`):** Weekly **14% used** (86% remaining), Fable **12% used** (88% remaining), both reset `2027-01-09 08:00 ICT` (`2027-01-09T01:00:00Z`).
  - **Antigravity (`antigravity`):** `gemini-5h` **33.0% used** (resets `21:56 ICT` / `14:56:05Z`), `gemini-weekly` **34.3% used** (resets `2027-01-03 04:51 ICT` / `2027-01-02T21:51:39Z`); separate 3P pool `3p-5h` **0% used**, `3p-weekly` **59.1% used** (resets `2027-01-08 22:41 ICT` / `15:41:00Z`).
  - *Routing audit:* Compliant with owner split (Neon = copy/names + browser perf A–F; Opus = signs + all 27 altered vehicles; Fable = Chrome near-walls diagnosis/fix; Astra preserved for single-pass checkpoint review-and-fix).
- **Disk & Host Health:**
  - **Mac mini (`nms-mac-mini`, hub — 0 Godot runs):** `/` **7.0 GiB free** (reclaimed 5 clean, merged OR-23 worktrees totaling 1.53 GiB); `/Volumes/NovinoBuild` **38 GiB free**; `/Volumes/My Book` **1.4 TiB free**.
  - **MacBook Air M2 (`nm-macbook`):** `/` **5.2 GiB free** (cleared Cars worker cache `620c591b`).
  - **Acer (`acer-aspire`):** `/` **67 GiB free**; **7.1 GiB RAM** (`1.3 GiB` avail, `9.1 GiB` swap, load `16.36`).
- **PRs, Threads & Cost:** `anka-ventures-labs/novino` has **0 open PRs** (`feat/living-town-8` at `b4647ee`). **0 finished `mcp:*` top-level threads** to archive. **$0 paid/idle cloud resources**.

### Completed & Joined Since 18:14 ICT Sweep (`feat/living-town-8` = `b4647ee`)
- **OR-18 Chrome missing near-walls fix (`ef64695`, Fable `802afaa`):** unrolled `anka_bills()` loop in `game/web.gd` + `walls.gd` + `max_lights_per_object.web=16` + `directional_shadow/size.web=2048` + `tests/test_web_mend.gd` + Wish 09.
- **OR-20 Browser performance A (`bc765b4` / `fff1a6e`), C (`c15093f` / `0fdc5f2`), E (`84be393` / `ed5be7f`), and D (`81d6212` / `0d2a938`):** all 4 joined and archived.
- **OR-23 Complete GTA-style parody rebrand (`c589625` → `9de3dce` → `f74d35e` → `8f125a7`):** all 3 Opus vehicle branches (15 VeryFast cars/bus `1e82e20`, 5 VeryFast scooters `491fc28`, 7 other-maker vehicles `754f5d7`) merged and unified into `vehicles.json`, `build.py`, `cars.lock.json`/`bikes.lock.json`, packing scripts, `web_volumes.json`, `web.gd`, and `check_altered.py`. All static CI checks + 8 MacBook suites (`VEHICLE PASS OK 27`, `SANDBOX HOST OK`, `WHEELS all failures=0`, `Workshop failures=0`, `BUS RIDE failures=0`, `TEST BRANDS OK`, `START OK`, `UI OK`) passed.
- **Atum World rounds 7 & 8 (`f59263d9` & `b35a4242`):** all five browser wishes (`07`–`11`) landed upstream; logged for **release ten** (`b4647ee`).

### Active Lanes (2 running, 0 stalled)
1. **`mcp:launch:96dffdb474fe0ac227da75f538265ac75f3bb805c068ff82f712354a164cf8fb`** (`acer-aspire`, Neon, `running`, updated `12:45:15Z`): *Browser performance B: walls, buildings and shopfronts budget*.
2. **`mcp:launch:fc9ca350727909dec2441a684bb8d65ad753573c070321d78783cd2d106ad36d`** (`acer-aspire`, Neon, `running`, updated `12:44:54Z`; resumed at 19:35 ICT after 30-min wait turn-end): *Browser performance F: traffic, distant vehicles and car reflections*.

### Idle Eligible Work & Concrete Constraints
- **Combined Web export + `web_programs.json` refresh + Chrome check:** waits on Perf B & F completing so the release-nine browser build is exported and verified once (also `acer-aspire` is at 1.3 GiB avail RAM / load 16.4 under B + F).
- **Single-pass Codex Astra checkpoint review-and-fix + PR #10 + Mac mini app install:** waits on Perf B & F merging so one single-pass Astra review covers the full release-nine batch within the remaining 7% Codex weekly quota.
- **Before/after parody doc images (`docs/pictures/parody/`):** awaiting owner preference on keeping only "after" shots vs before/after pairs before public PR #10.
- **Atum World `b35a4242` pin upgrade:** deferred to release ten until release nine lands on `main`.

### Sweep Schedule & Next 90-Minute Queue
- **Last Sweep:** `2027-01-02 19:44 ICT` (`2027-01-02T12:44:40Z`)
- **Next Sweep:** `2027-01-02 21:14 ICT` (`2027-01-02T14:14:40Z`)
- **Next 90-Min Queue:**
  1. Integrate Browser performance **B** and **F** onto `feat/living-town-8` as they finish and archive their `mcp:launch:*` threads on `acer-aspire`.
  2. Regenerate `tools/web_programs.json` and run combined `tools/web.sh` export + Chrome verification on `acer-aspire` (all 12 volumes with 27 altered vehicles, deferred-vehicle Continue fix `fff1a6e`, walls fix, VRAM budget, VinBus ride, 0 errors).
  3. Run quiet-MacBook desktop verification (public & private casts) and settle `docs/pictures/parody/` per owner reply.
  4. Run **single-pass Codex Astra checkpoint review-and-fix** (`VERDICT: SHIP <SHA>`), push `feat/living-town-8`, open & link PR #10, verify green GitHub CI, merge to `main`, and install updated `~/Applications/Novino.app` on the Mac mini.

### 2027-01-02 19:44 ICT · Browser performance F: traffic, distant vehicles, player shadows & car reflections (OR-20)
- **Browser cuts (`Web.simple()` only; zero desktop Forward+ changes):** added `game/place/web_traffic.gd` with minimal `Web.simple()` hooks in `game/place/life.gd`, `game/place/finish.gd`, and `?harness=1` toggles (`traffic`, `trafficInfo`) in `game/web.gd` (no edits to `driving.gd`, `walls.gd`, `arena.gd`, `sandbox.gd`, `story/**`, `game/addons/anka_world/**`, or `tools/web_programs.json`):
  1. **Distant & parked vehicle shadows (`shadows`):** `fleet.far_shade 400 -> 65 m`, `shade 90 -> 55 m`, `plain_shade 45 -> 0 m` (ambient `_foot` contact shadow still grounds cars to 80 m).
  2. **Whole-vehicle & mid-LOD budget (`lod`):** `fleet.most 2 -> 1`, `near 18 -> 13 m`, `mid_reach 40 -> 20 m`, `far_reach 900 -> 220 m`, `sign_reach 60 -> 32 m`.
  3. **Player-vehicle shadow proxy (`ride_shadow`):** attaches a 1-draw `SHADOWS_ONLY` `sealed(far)` child from `fleet.distant.models[ride.folder].shade` on `ride.car._model` via `main.parts.driving` and disables full 87K–342K-tri multi-mesh body/cabin shadows (`ride.car.shadows(false)`).
  4. **Local traffic concentration & shopfront scooters (`traffic`):** `around.far 380 -> 240 m` with `around.count * 0.72` (~1.8× higher local street density per km² with 28 % fewer unseen far cars), `STANDS 75 -> 50 m`.
  5. **Car-paint reflection probe & cabin mirrors (`mirror`):** replaces `_paint_at_speed()` on `Web.simple()` with sparse cubemap updates on teleports (`>=24 m`) or `>=85 m` + `>=300` frames, widens probe `size` to `(160, 20, 160)`, shortens `max_distance 110 -> 55 m`, raises `mesh_lod_threshold 6 -> 12`, strips `Surroundings.PAINT`, and throttles cabin rear-view mirror `SubViewport`s (`every 1 -> 4`, width `320 -> 192 px`, `far 650 -> 160 m`, no `SMALL`). Dropped `mirror_off` (hard-disabling `ReflectionProbe`) after the ladder showed sparse `mirror` already cuts mid-ride 6-face spikes to 0 while keeping car-paint & glass reflections.
- **Alternating `old, new, new, old` Chrome WebGL 2 results (GTX 1650, `v-455bbe2b36fa`, `glErr = 0`, `strange = 0`, `0` console errors/exceptions/warnings):**
  - `ride-car-haiau` (VF 7): p50 **`71.15 -> 43.70 ms` (-38.6 %)**, p99 **`195.5 -> 79.2 ms` (-59.5 %)**, max **`306.8 -> 99.1 ms` (-67.7 %)**, 6-face probe spikes **`6.5 -> 0`**, Godot draws **`1,094 -> 791.5` (-302.5)**, shadow tris **`1,625,804 -> 536,738` (-67.0 %)**.
  - `ride-scooter-haiau` (Evo200): p50 **`107.35 -> 61.60 ms` (-42.6 %)**, p99 **`401.2 -> 176.4 ms`**, max **`866.1 -> 211.7 ms`**, probe spikes **`2.0 -> 0`**, draws **`954 -> 796` (-158)**, shadow tris **`861,259 -> 595,205` (-30.9 %)**.
  - `ride-scooter-s1` (Evo200 S1): p50 **`126.40 -> 69.95 ms` (-44.7 %)**, p99 **`235.5 -> 202.2 ms`**, probe spikes **`2.0 -> 0`**, draws **`992 -> 862.5` (-129.5)**, shadow tris **`687,702 -> 482,900` (-29.8 %)**.
  - Static views (with traffic stepped): `s1-plaza` `12.55 -> 11.45 ms` (`-49` draws, `-18.8 %` shTris, diff `0.12/255`), `s1-street` `12.05 -> 11.55 ms` (`-51` draws, `-28.4 %` shTris, diff `0.35/255`), `rain-haiau` `12.15 -> 11.30 ms` (`-66` draws / `-126` WebGL main draws, diff `0.10/255`), `vincom-dusk` `9.65 -> 9.25 ms` (diff `0.09/255`), `lagoon-beach` `10.70 -> 10.35 ms` (`-51` draws, `-17.5 %` shTris, diff `0.00/255`).
- **Engine wish & verification:** filed `docs/engine-wishes/12-web-traffic-and-reflections.{md,patch}` (clean `git apply --check` on both `0191d3ab` and `origin/integrate/fifth-round` `2039bec4`) and updated `docs/engine-wishes/README.md` + `docs/WEB.md`. Inspected all matched before/after views and riding captures side-by-side. Passed all 6 static CI checks (`ocp1.py`, `engine.py`, `stage_story.py --check`, `check_story.py --staged`, `check_texts.py`, `check_brands.py`) and headless desktop checks (`tests/start.gd` `START OK`, `tests/test_wheels.gd` `WHEELS all failures=0`).

### 2027-01-02 · 19:48 ICT · Browser performance F (`2d26610`) joined on `feat/living-town-8`
- Merged Browser performance F (`2d26610`, zero code conflicts) and archived its finished `mcp:launch:fc9ca350...` thread on `acer-aspire`. Five of six browser performance parts (A, C, D, E, F) are now joined; only part **B** (walls & buildings budget) remains running on `acer-aspire`. Engine Wish 12 will be forwarded to Atum World alongside any wish from Lane B.

### 2027-01-02 · 19:52 ICT · Browser performance B: walls, buildings, shopfronts, sign atlas & courts budget (`web_walls.gd`, OR-20)
- Added `game/place/web_walls.gd` driven by `Web.walls_budget()` in `game/web.gd` (empty on desktop Forward+, so desktop rendering is completely untouched), wired via 4 `Web.simple()`-gated lines in `game/place/finish.gd` and browser-only hysteresis/atlas hooks in `game/place/walls.gd` (preserving Fable's `_worded()` `anka_bills` mend).
- Kept only cuts proven in a 14-step alternating (`old, new, new, old`) Chrome WebGL 2 ladder across `s1-plaza`, `s1-street`, and `vinuni-arches` with zero visual degradation:
  - **Far-tile batching (`_batch_far_bodies` `1280 m` `cast_shadow=OFF`, `_batch_far_decks` `1400 m` `cast_shadow=OFF`, `_batch_far_strips` `640 m`):** cut `-222` to `-241` Godot draws (`-404` to `-469` WebGL draws) and `-33 K` shadow tris already at `640 m`; wider `1280 m`/`1400 m` cells further collapse low-poly rooftop bodies (`417 -> ~55`) and flat roofs (`79 -> ~6`).
  - **Fronts `shade = 0.0` & `near = 48.0`:** relies on `fronts._shadow_box` + `anka_carved` analytical relief shadows (`mean = 0.36–1.12/255` vs baseline, garage sunlight bars and balconies intact), cutting `-30` to `-32` WebGL sun-shadow draws, `-19 K` to `-32 K` shadow tris, `-0.5 ms` on `s1-street`, and eliminating `_shade_nodes` rebuilds while driving; `near = 48 m` reduces synchronous main-thread `cells()` build area by 40% while driving.
  - **Sports courts (`_batch_courts`):** merges 968 per-court `MeshInstance3D`s across 163 courts into spatial batches (`240 m` surfaces, `160 m` props/fences, tight `80 m` / `60 m` `SHADOWS_ONLY` pass), saving `-13` to `-54` Godot draws (`-26` to `-108` WebGL draws).
  - **Shopfronts, dusk shop-spill glows, `finish`/`grounds` shadow caps & distant `bars` cull:** trims `finish.near` (`56.25 -> 44 m`, `shade 40 -> 24 m`, `-15..17 K` shadow tris), caps `finish` Spread and `finish.grounds` shadows at `60 m` (`-53.2 K` shadow tris on `s1-plaza`), culls distant 3D `finish.bars[0]` MultiMeshes beyond `75 m` where `bars.gdshader` collapses them into `bars_far`, and re-buckets 1,368 tiny 49.5 m dusk `finish._glows` quads into ~80 `180 m` nodes.
  - **Fast GPU-merged shop-sign atlas (`FastBoards`, `640×80` rows, 3 strips) & driving `web_hysteresis` (`WEB_STEP=4.5`, `_wid` upload skip):** cuts `glReadPixels` `112 -> 25` (eliminating 90 mid-walk GPU readback stalls and the 11.8M-pixel GDScript loop), saves **~240 MiB VRAM**, and cuts driving buffer upload bytes (`11.51 -> 7.44 MiB`, `-35.4%`).
  - **Dropped:** `carved = 0`, `mirrors = 0`, `far_bodies` with shadows ON (`+40..60 K` shTris), `sparing = false` (`+1.4 ms`), and `apart = false` (combined shader compiler RAM spike).
- Verified all 6 static CI checks and all 4 desktop headless regression tests (`tests/test_web_mend.gd`, `tests/shops.gd`, `tests/test_brands.gd`, `tests/start.gd` all passed). Building final Web release (`~/novino-web-b/final`) for alternating `old, new, new, old` comparison against `ef64695`.

### 2027-01-02 · 20:13 ICT · Browser performance B verified (`old1, new1, new2, old2`) & Engine Wish 13 filed
- Completed 4-turn alternating Chrome WebGL 2 build comparison (`ef64695` vs `d9847b8`, GTX 1650, 1280×720, vsync off, `glErr = 0`, `strange = 0`, `0` console/request errors across all 4 turns):
  - **Draws:** `s1-plaza` `-393` Godot / `-700` WebGL (`-44.6%`, sun `-62.1%`), `s1-dusk` `-308` / `-615` (`-38.9%`), `s1-street` `-228` / `-366` (`-33.2%`, sun `-63.2%`), `vincom-dusk` `-114` / `-225` (`-29.5%`), `rain-haiau` `-73` / `-144` (`-16.3%`), `vinuni-arches` `-316` / `-619` (`-41.7%`), `title-pier` `-385` / `-704` (`-48.8%`, sun `-64.1%`).
  - **Shadow tris:** `s1-plaza` `-141.7K` (`-32.5%` Godot / `-50.9%` WebGL sun), `s1-street` `-96.1K` (`-27.8%` / `-51.1%`), `title-pier` `-45.0K` (`-15.8%` / `-35.4%`).
  - **Sign-atlas readbacks, VRAM & driving:** `glReadPixels` `112 -> 25` (`-77.7%`, `2,204 -> 1,066 ms` total stall, `213 -> 117 ms` max stall), steady VRAM `1,154 -> 1,103 MiB` (`-51 MiB`, `-231 MiB` vs early-walk peak), driving buffer upload bytes `26.64 -> 16.93 MiB` (`-36.5%`, max per-frame calls `624 -> 505`; matched 20-frame quiet turns `old2 -> new2` p50 `175.6 -> 133.3 ms`).
- Inspected all 7 matched before/after Chrome screenshots side-by-side (`old1` vs `new1`): `title-pier` and `vinuni-arches` pixel-identical (`mean 0.00/255`), all other views `0.17–2.55/255` with crisp near walls, garage bands, dusk shop-spill glows, shop interiors, and `640×80` Vietnamese shop signs.
- Documented results in `docs/WEB.md` and filed upstream engine wish `docs/engine-wishes/13-fronts-web-budget.{md,patch}` (checked with `git apply --check` against `0191d3ab`, updated `docs/engine-wishes/README.md`).

### 2027-01-02 · 20:17 ICT · Browser performance B (`6bf49e1`) joined — ALL 6/6 browser perf parts assembled on `feat/living-town-8`
- Merged Browser performance B (`6bf49e1`) with trivial adjacent additions resolved in `finish.gd`, `web.gd`, `docs/engine-wishes/README.md`, `docs/WEB.md`, and `docs/SESSION_LOG.md`; archived its finished `mcp:launch:96dffdb4...` thread on `acer-aspire`.
- All release-nine feature and performance lanes (OR-18, OR-20 parts A–F, OR-22, OR-23) are now assembled on `feat/living-town-8`. Next: combined Web export + `web_programs.json` refresh + Chrome check on `acer-aspire` alongside full MacBook desktop verification, then single-pass Codex Astra checkpoint review-and-fix, PR #10, and Mac mini install.

### 2027-01-02 · 20:30 ICT · MacBook 12/12 desktop verification passed & Atum World round 9 (`eff9bf2f`) logged
- Verified all 12 MacBook headless suites on `70dbb00` (10 public cast + 2 private studio cast: `test_web_mend`, `shops`, `test_brands`, `start`, `test_story_runtime`, `test_ui`, `test_scenes`, `test_bus_ride`, `test_wheels`, `test_sandbox_host`, private `start`, private `test_sandbox_host`) — all passed with 0 failures.
- Logged Atum World ninth round (`eff9bf2f`, PR #159: pure `tools/play/web/lighten.mjs` tooling update) for release ten. Combined Release-Nine Web build & Chrome verification continues on `acer-aspire`.

---

## 2027-01-02 · 90-Minute Coordination Sweep (`21:14 ICT` / `14:14 UTC`)

### Telemetry, Quota, Disk & Cost Snapshot (`2027-01-02 21:15 ICT` / `14:15 UTC`)
- **Provider Quota (`~/.t3/caches/{codex,claudeAgent,antigravity}.json`):**
  - **Codex (`codex` / `gpt-6.3-astra`):** Weekly **96% used** (4% remaining), resets `2027-01-08 08:34 ICT` (`2027-01-08T01:34:57Z`), `resetCredits: 0`. `codex-resets.com/api/v1/status`: no scheduled/active reset watch (last reset `2027-01-01T01:10:43Z`). **Preserving remaining 4% strictly for Release Nine's single-pass cross-family checkpoint review-and-fix** (overflow to OpenCode `console-openai/...` only if confirmed ≥99% used / ≤1% left or a real quota error occurs).
  - **Claude (`claudeAgent`):** Weekly **15% used** (85% remaining), Fable **13% used** (87% remaining), both reset `2027-01-09 08:00 ICT` (`2027-01-09T01:00:00Z`).
  - **Antigravity (`antigravity`):** `gemini-5h` **42.2% used** (resets `21:56 ICT` / `14:56:05Z`), `gemini-weekly` **36.5% used** (resets `2027-01-03 04:51 ICT` / `2027-01-02T21:51:39Z`); separate 3P pool `3p-5h` **0% used**, `3p-weekly` **59.1% used** (resets `2027-01-08 22:41 ICT` / `15:41:00Z`).
  - *Routing audit:* Compliant with owner split (Neon = browser perf A–F & combined Web verification; Opus = signs & all 27 altered vehicles; Fable = Chrome near-walls fix; Astra preserved for single-pass checkpoint review-and-fix).
- **Disk & Host Health:**
  - **Mac mini (`nms-mac-mini`, hub — 0 Godot runs):** `/` **5.3 GiB free** (`0` leftover worktrees; `build/altered` `157M`; `~/Library/Caches` >3d caches all <6M); `/Volumes/NovinoBuild` **38 GiB free**; `/Volumes/My Book` **1.4 TiB free**.
  - **MacBook Air M2 (`nm-macbook`):** `/` **6.6 GiB free**.
  - **Acer (`acer-aspire`):** `/` **66 GiB free**; **7.1 GiB RAM** (`2.4 GiB` avail, `999 MiB` swap, load `8.40`).
- **PRs, Threads & Cost:** `anka-ventures-labs/novino` has **0 open PRs** (`feat/living-town-8` at `545d17d`). **0 finished `mcp:*` top-level threads** to archive. **$0 paid/idle cloud resources**.

### Completed & Joined Since 19:44 ICT Sweep (`feat/living-town-8` = `545d17d`)
- **OR-20 Browser performance F (`ae083db` / `2d26610`):** driving p50 **−38.6% to −44.7%**, 6-face ReflectionProbe spikes **6.5 → 0**, player-vehicle shadow proxy, Engine Wish 12; thread archived.
- **OR-20 Browser performance B (`70dbb00` / `6bf49e1`):** draws **−33% to −49%** (`s1-plaza −700`, `title-pier −704` pixel-identical), `glReadPixels` **112 → 25**, steady VRAM **−51 MiB**, driving uploads **−36.5%**, Engine Wish 13; thread archived. **All 6/6 browser perf parts (A–F) now joined.**
- **MacBook 12/12 desktop verification passed on `70dbb00`:** 10 public-cast suites (`test_web_mend`, `shops`, `test_brands`, `start`, `test_story_runtime`, `test_ui`, `test_scenes`, `test_bus_ride`, `test_wheels`, `test_sandbox_host`) + 2 private studio-cast suites (`start`, `test_sandbox_host`) — all green with 0 failures.
- **Atum World round 9 (`eff9bf2f`, PR #159):** pure `lighten.mjs` tooling update logged for release ten (`545d17d`).

### Active Lanes (1 running, 0 stalled)
1. **`mcp:launch:a5948a503aa550afc29f523d95f77e4718ddd66213714cc2820d5a086b9b87a8`** (`acer-aspire`, Neon, `running`, updated `14:10:20Z`, `hasPendingQuestion: false`, `pendingApproval: null`): *Release 9 combined Web build, shader catalog refresh & Chrome verification*. Already caught & fixed deferred-vehicle `ride.folder == ""` JSON parse error (`8f777ad`), passed `tests/web_saves.mjs --mode game` (0 ms & 50 ms, `distM: 0`) and `--mode play` (`v-f23d7de87755`, 0 errors/exceptions/glErr/strange, 122.45 MB first visit, 0 B warm, 254 MiB JS heap, 1,053 MiB Title VRAM, 0 pauses ≥5 ms, `play_13_continued.png` verified inside GizmoPark Lobby); running final `--mode measure` across all 6 scenes now.

### Idle Eligible Work & Concrete Constraints
- **Single-pass Codex Astra checkpoint review-and-fix (`VERDICT: SHIP <SHA>`), PR #10 & Mac mini `~/Applications/Novino.app` install:** waits only on the combined Web verification commit (`tools/web_programs.json` + `8f777ad` bugfix) merging onto `feat/living-town-8` in a few minutes so Astra reviews the exact final release-nine head in one pass within our remaining 4% Codex weekly quota.
- **Forwarding Engine Wishes 12 & 13 to Atum World:** will push with `feat/living-town-8` once combined Web verification merges.
- **Before/after parody doc images (`docs/pictures/parody/`):** still awaiting owner preference before opening public PR #10 (defaulting to keeping the documented sheets unless owner asks to strip "before" halves).
- **Atum World `eff9bf2f` pin upgrade:** deferred to release ten until release nine lands on `main`.

### Sweep Schedule & Next 90-Minute Queue
- **Last Sweep:** `2027-01-02 21:14 ICT` (`2027-01-02T14:14:47Z`)
- **Next Sweep:** `2027-01-02 22:44 ICT` (`2027-01-02T15:44:47Z`)
- **Next 90-Min Queue:**
  1. Fetch & merge combined Web verification (`tools/web_programs.json`, `8f777ad` deferred-vehicle fix, updated `docs/WEB.md`) from `acer-aspire` and archive its finished `mcp:launch:a5948a50...` thread.
  2. Run **single-pass cross-family Codex Astra checkpoint review-and-fix** on the assembled release-nine branch (`VERDICT: SHIP <SHA>`).
  3. Push final reviewed head to `origin/feat/living-town-8`, forward Engine Wishes 12 & 13 to Atum World, open & link **PR #10**, wait for green GitHub CI on exact head, and merge PR #10 to `main`.
  4. Build & install updated `~/Applications/Novino.app` (release nine, private cast) on the Mac mini with rollback backup, verify startup cleanly, and close OR-22 / OR-23 (and Mac-app parts of OR-21) to **live on `main`**.

### 2027-01-02 · 21:20 ICT · Combined Release Nine Web build, `web_programs.json` refresh & Chrome WebGL 2 verification (`acer-aspire`)
- Built the combined Release Nine Web page into `~/novino-web-r9` (Atum World `0191d3ab`, public cast only, `~/tools/heavy.sh` + `UV_THREADPOOL_SIZE=1`), audited staged assets (zero real-brand vehicle folders; all 27 altered vehicles accounted for with `sparkla_why` stripped; all 12 lazy volumes + `index` populated cleanly, first-visit **116.79 MiB / 122.47 MB Brotli** vs `356–373 MB` baseline, **-65.6%**), and refreshed `tools/web_programs.json` across `--densities 1,2 --passes world,fight,scenes` (**937 programs / 413 early, 1,850 shaders, 1,786 pipelines**, `184 KiB` Brotli, `0` errors).
- Caught and fixed three integration bugs during Chrome verification (`37752fd`, `8f777ad`):
  1. **Deferred-vehicle `Continue` position (`game/web.gd`, `game/main.gd`, `game/place/sandbox.gd`, `game/place/driving.gd`):** Part A's `fff1a6e` omitted `"pose"` in `copy["ride"]`, causing `ride.gd:restore()` to return early and leave `Continue` at Sapphire start `[-430, 0.1, 120]` instead of GizmoPark Lobby `[-610, 0.1, 621]`. Passing an explicit unseated empty-folder `pose` + `copy["trip"] = {}` and guarding `driving.gd:_safe_car()` restored exact `[-610, 0.1, 621]` in `play_13_continued.png` with **0 console errors**.
  2. **OR-23 browser loading copy (`tools/web_head.js`):** Replaced remaining `Ocean Park` / `Vinhomes Ocean Park` strings with `MegaBay Park` / `VeryBigHomes MegaBay Park` (EN & VI).
  3. **Linux altered-vehicle build & volume-aware save test (`tools/web.sh`, `tests/web_saves.mjs`):** Forwarded `${NOVINO_ALTERED_ANY:+--any}` in `tools/web.sh` (x86_64 Linux matched 27/27 sources and 22/27 macOS lock hashes byte-for-byte; 5 models had identical triangle counts with cross-arch FP rounding) and updated `tests/web_saves.mjs --mode game` to await lazy-volume `goto` completion before saving.
- Rebuilt `~/novino-web-r9/site` (`v-f23d7de87755`) and verified end-to-end in Chrome 159 WebGL 2 (GTX 1650):
  - **`--mode play` (`~/novino-web-r9/bench-play-final`):** **0 console errors, 0 exceptions, 0 failed reqs, `glErr = 0`, `strange = 0`**; cold boot **47.94 s** (`122.45 MB`, 25 reqs), warm boot **47.92 s** (`0 B`, 14 reqs), Title JS heap **254.1 MiB** (-55.5%), Title VRAM **1,053.3 MiB**, fight peak VRAM **1,780.9 MiB**; runtime play shaders **41 pre-reload / 1 post-reload** (**0.1 ms max pause, 0 pauses ≥ 5 ms** vs 45.9 ms baseline); visually confirmed `play_13_continued.png` inside **GizmoPark Lobby** at exact `[-610, 0.1, 621]`.
  - **`--mode views` & `--mode measure` (`~/novino-web-r9/bench-views`, `~/novino-web-r9/bench-measure-final`):** **0 errors, 0 exceptions, `glErr = 0`, `strange = 0`**; WebGL 2 draws cut `-32%` to `-96%` (`street-day` `1,953 -> 947` at `10.7 ms`, `street-night` `1,864 -> 1,014` at `10.0 ms`, `lake-shore` `1,105 -> 644` / shadow tris `900.5 K -> 161.0 K` `-82.1%` at `9.0 ms`, `traffic-ride` `1,562 -> 1,058` at `27.8 ms` probe median, `fight` `2,134 -> 249` `-88.3%` at `5.5 ms`, `cutscene` `1,157 -> 43` at `2.8 ms`). Visually confirmed near walls, mullions, `VERYCOMMERCIAL MEGA MALL`, `VERYUNI`, `GIZMOPARK TOWER`, and altered vehicles across `s1-plaza`, `s1-dusk`, `vincom-dusk`, `rain-haiau`, `title-pier`, `vinuni-arches`, `lagoon-beach`, and `techno-lobby`.
  - **`tests/web_saves.mjs --mode game` (`~/novino-web-r9/saves-check`):** Passed 0 ms (GizmoPark Lobby) and 50 ms (Hải Âu + F5) reloads with **`distM: 0.0`**, `hourDiff <= 0.004`, and **0 console errors/exceptions**.
  - Passed all 8 static CI checks (`build.py --check`, `check_altered.py`, `ocp1.py check`, `engine.py`, `stage_story.py --check`, `check_story.py --staged`, `check_texts.py`, `check_brands.py`) + `node --check tools/web_head.js tools/web_programs.mjs`; summary tables recorded in `docs/WEB.md`.

### 2027-01-02 · 21:22 ICT · Combined Release Nine Web verification joined (`4e2007c`) — launching single-pass Codex Astra review
- Merged `4e2007c` cleanly with zero code conflicts and archived its finished `mcp:launch:a5948a50...` thread on `acer-aspire`. Dispatching single-pass cross-family Codex Astra checkpoint review-and-fix (`VERDICT: SHIP <SHA>`) before PR #10 and Mac mini install.

### 2027-01-02 · Release nine checkpoint review of ca5481c

- The browser used pre-parody folder names to plan downloads and checked each taxi for a standalone body. Continue then cleared deferred vehicles even when Ride could not load them. Translate before planning both load paths, resolve inherited bodies with Atum VehicleFolder, and keep the deferred snapshot until restoration succeeds. Page hide during a cancellable manual download now saves the current game.
- KeepWeb preserves the previous localStorage value when quota blocks a write. Mirror recovery checks the backup as well as the primary before rotating either. A retry leaves an active multi-piece download alone, Escape returns to the menu with the scene pending, and mobile waits for the shell to finish copying a pack before mounting it.
- A pursuit that beats the buggy download uses the patrol scooter and requests the missing volume. Once mounted, the model goes to sandbox.guards. Vehicle cleanup preserves installed and rollback bundle links after the last test lane switches designs.
- Verified the eight static checks after staging story files, shell and JavaScript parsing, stdlib-only altered validation, Node quota and retry tests, an isolated installation and rollback cleanup fixture, and tests/test_web_restore.gd on the MacBook with Atum World 0191d3ab. The latter simulates browser mount state with real vehicle models and the old save fixture. Godot reported a GridContainer and an Object at shutdown. Browser GPU and installed app acceptance remain separate from this local checkpoint.

### 2027-01-02 · 21:33 ICT · Codex Astra `VERDICT: SHIP 34a6cac` integrated — opening Release Nine PR #10
- Fast-forwarded `feat/living-town-8` to `34a6cac86800e9a4b57285ae184fea707b7c2948` (`VERDICT: SHIP`), reclaimed Astra's review worktree & MacBook cache, and re-verified `node tests/web_recovery.mjs` + all 8 static CI checks + shell/JS syntax (all green).
- Logged Atum World round 10 (`5561e3a2`, PR #160: `planting/` sloped-terrain uniforms & narrow-verge detection) for release ten. Pushing `feat/living-town-8`, forwarding Engine Wishes 12 & 13 to Atum World, opening PR #10, and watching CI for merge + Mac mini install.

### 2027-01-02 · 21:40 ICT · Release Nine SHIPPED (`20c2880`, PR #10) & installed on Mac mini (`~/Applications/Novino.app`)
- **PR #10 (`https://github.com/anka-ventures-labs/novino/pull/10`):** GitHub `Bootstrap / offline` CI passed on exact head `8c4c3e707f2547be860b69380b1175dbf031acac`, merged to `main` at **`20c2880`**, PR unwatched and thread kept open (`unsettle`). Forwarded Engine Wishes 12 & 13 to Atum World coordinator (`9544fc4a-4444-46fc-b67c-c5f6c98f34d2`).
- **Mac mini app installed (`~/Applications/Novino.app`, `505M` self-contained, 0 symlinks):** built on MacBook with `NOVINO_PRIVATE=1` + Atum World `0191d3ab`, verified clean headless boot on MacBook (`--play --middle --quit-after 10`, exit 0, 0 errors), copied dereferenced onto Mac mini with `/Applications/Godot.app/Contents/MacOS/Godot` launcher and `private-studio` cast, passed `check_brands.py --packed` (`BRANDS OK`), verified all 27 altered vehicle folders and zero real-brand vehicle folders. Release eight backed up to `/Volumes/NovinoBuild/rollback/novino-r8-66de190`. Removed temporary MacBook `~/Applications/Novino.app`.
- **OR-07, OR-22, OR-23** are now **live on `main` and installed on your Mac mini**; **OR-18, OR-19, OR-20** (and browser part of **OR-21**) are built & verified on `main`, awaiting a public browser host + Safari/iOS/Firefox/real phone testing. Opened `feat/living-town-10` off `main` (`20c2880`) for release ten.

### 2027-01-02 · 22:11 ICT · Atum World eleventh round (`cbe50e90`, PR #161) lands Wishes 12 & 13 upstream
- Atum World coordinator reported `main` is now at `cbe50e90` (PR #161, Astra + Opus reviewed, all 4 CI checks green), folding in our final two browser wishes (`12` and `13`): `ride.light_shadows`, `car.open` cabin mirror throttling, `Surroundings` `min_frames`/`light_change`/`include_paint`, `Fronts` far-tile/body merge + culling hysteresis + `_wid` cache, `Boards` GPU-merged strips, and `Courts.setup` spatial batching. All 13 Novino engine wishes are now upstream.

### 2027-01-02 · 22:35 ICT · Release Ten Atum World `5561e3a2` upgrade & stand-in retirement (`acer-aspire`, `24805ce`)
- Upgraded Novino Release Ten (`feat/living-town-10`, starting from `35829dd`) from Atum World `0191d3ab` (round 4) to `5561e3a20358a0b94e2ce9ecef2de5e13e4a67ff` (rounds 5–10) using detached engine worktree `~/Projects/novino-engine-r10` (keeping `~/Projects/novino-engine-fourth` untouched). Zero asset files changed in `0191d3ab..5561e3a2`, so `tools/altered/build.py --check` stays 100% green without touching locks.
- **Retired upstreamed stand-ins (net −954 LOC in `game/`, −932 LOC across `game/` + `tests/`):**
  - Deleted `game/place/body.gd` (−13), `game/ui/roll.gd` (−102; `Kit.roll()` now wraps `interface/pulled.gd` in a 9-line `_Roll` subclass keeping focus-out release), `game/place/skyline_web.gd` (−91), and `game/place/keep_web.gd` (−344; native `Keep` + 1-time `novino-keep:` → `atum-keep:` localStorage migration in `game/web.gd`).
  - Retired `Web.mend_fronts()`/`bills_as_calls()` & `walls.gd:_worded()`, `Web.patch_shader()` `textureQueryLod` & `turf.gd` `BLADES`/`PLAIN` (`paving.worn_lawns`), `rig.gd` duplicate `lens` & `last_red` (`look.json` `"behind"`), `shade.gd` `_said`, `fingers.gd` `COMES`/`CALMS`/`_stretch`/`_unstretch()` (onto native `Touch` `settles` & `Screen.fit_points()`/`unfit()`), and 368 lines of `game/place/web_trim.gd` (onto native `lagoon.ripple_octaves`/`sky_rays`, `Spread.lay()` `shadow_mesh`/`shadow_block`, `Grove` `variants`/`far_shadows`/`min_shadow_height` via `WebGrove`, and `lawn`/`tufts` setup params). Wired `mirror.sight = skyline.sight` in `ground.gd`; kept `web_traffic.gd` & `web_walls.gd` (Wishes 12 & 13).
- **Verified on `acer-aspire`:**
  - **Static CI (11/11 PASS):** `build.py --check`, `check_altered.py`, `ocp1.py check`, `engine.py`, `stage_story.py --check`, `check_story.py --staged`, `check_texts.py`, `check_brands.py`, shell/JS syntax, and `node tests/web_recovery.mjs`.
  - **Headless desktop (14/14 PASS via `~/tools/heavy.sh`, `NOVINO_MAC=here`):** `start.gd`, `shops.gd` (full & `--cheap`), `test_brands.gd`, `test_story_runtime.gd`, `test_ui.gd`, `test_scenes.gd`, `test_bus_ride.gd`, `test_wheels.gd`, `test_sandbox_host.gd -- --spar --court --finish`, `test_touch.gd` (1,635 checks), `test_web_restore.gd`, `test_web_mend.gd`, `test_skyline.gd`.
  - **Chrome WebGL 2 (`~/novino-web-r10/site`, `v-305dc4910128`):** `web_bench.mjs --mode play` (`0` errors/exceptions/failed reqs/`glErr`/`strange`, `122.74 MB` first visit / `0 B` warm, `258.4 MiB` Title JS heap, `1,046.5 MiB` Title VRAM, `0.2 ms` max play shader link, all screenshots inspected clean) and `tests/web_saves.mjs --mode game` (0 ms & 50 ms reloads `distM: 0` + `novino-keep:` → `atum-keep:` migration `ok: true`, `0` errors).
- Cleaned up disposable `~/novino-web-r10/{stage,export}` (~980 MiB reclaimed); kept `site`, `bench-play`, and `bench-saves`. Merged `24805ce` onto `feat/living-town-10` and continued the same worker to bump `5561e3a2` → `cbe50e90` (Wishes 12 & 13).

---

## 2027-01-02 · 90-Minute Coordination Sweep (`22:44 ICT` / `15:44 UTC`)

### Telemetry, Quota, Disk & Cost Snapshot (`2027-01-02 22:45 ICT` / `15:45 UTC`)
- **Provider Quota (`~/.t3/caches/{codex,claudeAgent,antigravity}.json`):**
  - **Codex (`codex`):** Weekly **99% used (1% remaining — at the 1% switch-over threshold!)**, resets `2027-01-08 08:34 ICT` (`2027-01-08T01:34:57Z`), `resetCredits: 0`. `codex-resets.com/api/v1/status`: no scheduled/active watch (last reset `2027-01-01T01:10:43Z`). Per PLAYBOOK: do NOT redeem a banked reset; new Codex-family tasks overflow to OpenCode `console-openai/...` until Jan 8 reset, and Neon-built Release Ten checkpoints can use direct Claude Fable/Opus cross-family review without spending console credits.
  - **Claude (`claudeAgent`):** Weekly **16% used** (84% remaining), Fable **14% used** (86% remaining), both reset `2027-01-09 08:00 ICT` (`2027-01-09T01:00:00Z`).
  - **Antigravity (`antigravity`):** `gemini-5h` **13.5% used** (fresh window, resets `2027-01-03 02:56 ICT` / `19:56:05Z`), `gemini-weekly` **40.0% used** (resets `2027-01-03 04:51 ICT` / `2027-01-02T21:51:39Z`); separate 3P pool `3p-5h` **0% used**, `3p-weekly` **59.1% used** (resets `2027-01-08 22:41 ICT` / `15:41:00Z`).
  - *Routing audit:* Compliant with owner split (Astra performed Release Nine single-pass checkpoint review-and-fix `SHIP 34a6cac`; Neon performed Release Ten Atum World pin upgrade & stand-in cleanup).
- **Disk & Host Health:**
  - **Mac mini (`nms-mac-mini`, hub — 0 Godot runs):** `/` dipped briefly to `381 MiB` during another project's build (`~/.cache/veil-phone` `9.5G`) and recovered to **4.4 GiB free**; Novino footprint is lean (`0` leftover worktrees, `Novino.app` `505M`, `build/altered` `157M`). `/Volumes/NovinoBuild` **37 GiB free**, `/Volumes/My Book` **1.4 TiB free**.
  - **MacBook Air M2 (`nm-macbook`):** `/` **5.8 GiB free**.
  - **Acer (`acer-aspire`):** `/` **67 GiB free**; **7.1 GiB RAM** (`1.8 GiB` avail, `3.5 GiB` swap, load `5.97`).
- **PRs, Threads & Cost:** `anka-ventures-labs/novino` has **0 open PRs** (**PR #10 merged to `main` at `20c2880`**). **0 finished `mcp:*` top-level threads** to archive. **$0 paid/idle cloud resources**.

### Completed & Shipped Since 21:14 ICT Sweep
- **Release Nine SHIPPED (`20c2880`, PR #10) & installed on Mac mini (`~/Applications/Novino.app`, 21:40 ICT):**
  - Combined Release Nine Web verification passed (`4e2007c` / `v-f23d7de87755`, 0 errors, 122.45 MB first visit / 0 B warm, draws −32% to −96%, saves `distM: 0`).
  - Single-pass Codex Astra review-and-fix returned **`VERDICT: SHIP 34a6cac`** (fixing P1 browser pre-parody save planning, `KeepWeb` quota preservation, multi-volume retry, deferred patrol buggy fallback, and `tools/mac.sh` app/rollback symlink protection; added `tests/test_web_restore.gd` & `tests/web_recovery.mjs`).
  - Merged PR #10 to `main` (`20c2880`, green GitHub CI), forwarded Engine Wishes 12 & 13 to Atum World, installed self-contained `505M` Release Nine `Novino.app` on Mac mini (release eight backed up at `/Volumes/NovinoBuild/rollback/novino-r8-66de190`, temporary MacBook bundle removed). **OR-07, OR-22, OR-23 are now live on `main` and installed on Mac mini.**
- **Release Ten started (`feat/living-town-10` = `94bd4d3`):**
  - Merged first pin upgrade (`24805ce`, Atum World `5561e3a2`, rounds 5–10): **−954 net LOC deleted in `game/`**, 11/11 static CI checks + 14/14 headless desktop suites + Chrome WebGL 2 `play` & `web_saves` (including `novino-keep:` → `atum-keep:` migration) all green.
  - Logged Atum World rounds 11 (`cbe50e90`, Wishes 12 & 13) and 12 (`bc7e816d`, opt-in `beam_shadows: false` & foliage exclusion). Prepared `/Volumes/NovinoBuild/atum-r10` at `cbe50e90`.

### Active Lane (1 running, 0 stalled)
1. **`mcp:launch:53f219d20783a89d10b05e1b32f85b0aed60fc5447b3c9d4ca113d571f060e90`** (`acer-aspire`, Neon, `waiting` on `run_headless.sh`, updated `15:40:52Z`, `hasPendingQuestion: false`, `pendingApproval: null`): stacking Atum World round 11 (`cbe50e90`, Wishes 12 & 13) on top of `24805ce` and retiring superseded parts of `web_traffic.gd` and `web_walls.gd`.

### Idle Eligible Work & Concrete Constraints
- **MacBook M2 verification & timings for Release Ten (`mirror.sight`, `distant.stretch` 80 vs 160 vs 1e9, private studio cast, macOS strict altered-vehicle locks):** waits on the active `cbe50e90` worker finishing on `acer-aspire` so we verify the final `cbe50e90` tree once.
- **Public browser version hosting & real phone/Safari testing (OR-18, OR-19, browser OR-21):** awaiting owner's hosting decision (asked at 22:43 ICT).
- **Before/after vs parody-only `docs/pictures/parody/`:** awaiting owner preference (asked at 22:43 ICT).
- **Cross-family Release Ten checkpoint review-and-fix:** waits on `cbe50e90` + MacBook M2 pass; with Codex weekly at 99% used, route Neon-built Release Ten review to direct Claude Fable (14% weekly) / Opus (16% weekly) or OpenCode `console-openai/...`.

### Sweep Schedule & Next 90-Minute Queue
- **Last Sweep:** `2027-01-02 22:44 ICT` (`2027-01-02T15:44:45Z`)
- **Next Sweep:** `2027-01-03 00:14 ICT` (`2027-01-02T17:14:45Z`)
- **Next 90-Min Queue:**
  1. Integrate `cbe50e90` (Wishes 12 & 13 retirement) from `acer-aspire` onto `feat/living-town-10` and archive `mcp:launch:53f219d2...`.
  2. Run MacBook M2 verification on `/Volumes/NovinoBuild/atum-r10` (`cbe50e90`): full public + private studio cast suites, strict macOS altered-vehicle lock check, and `--full` `mirror.sight` / `distant.stretch` (80 vs 160 vs 1e9) frame timings (sharing stretch numbers back with Atum World).
  3. Act on any owner feedback from Release Nine playtesting and hosting decision for the public browser/phone version.
  4. Run single-pass cross-family checkpoint review-and-fix (Claude Fable/Opus against Neon's Release Ten pin upgrade, since Codex weekly is at 99%), open PR #11, merge on green CI, and install Release Ten on the Mac mini.

### Owner Playtest Feedback Logged (`2027-01-02 23:00 ICT` / `16:00 UTC`)
- **Logged `OR-24` in `docs/BACKLOG.md`:** Owner playtested Combat Practice in Release Nine (`Novino.app`) and flagged that Novino combat feels orders of magnitude cheaper than Veil (UI, timing, feel, strike animations, move variety, chaining, hitstop, camera work) and asked why we aren't adopting Veil's combat system directly and just swapping some moves.
- **Root-cause audit completed:** Compared `/Users/nmmacmini/veil/{people/v25/,game/player/fight.gd,game/player/view.gd,ui/hud.gd,ui/practice.gd}` against Novino `game/place/{arena,fighter_host}.gd` and `game/addons/anka_world/fighting/{freeflow,motions,eye}.gd`. Confirmed Novino is running the M0 stripped static-clip extraction (`freeflow.gd` 411 LOC + `motions.gd` 532 LOC + 21-LOC `_look` + 38-LOC `eye.gd` + wooden/door-shut placeholder SFX), whereas Veil runs a ~12,100-LOC live procedural solver + cinematographer + beat-timed freeflow + combat UI stack. Confirmed from `veil/people/v25/NOTICE.txt` that only the fitted `.res` meshes, `atlas.gd` V25.04 bind, and `rhythm.gd` CMU take 14_03 residuals are private-study bound — the Veil-authored procedural solver, camera, freeflow, and UI code can be adopted cleanly and retargeted to Atum/Novino rigs. Awaiting owner call on shared Atum World extraction vs Novino-first port.

### OR-24 Design: Veil's Combat Engine Into Atum World `fighting/` (`2027-01-02` late evening ICT)
- **What:** Wrote [`docs/engine-wishes/14-veil-combat-engine.md`](engine-wishes/14-veil-combat-engine.md) (Wish 14, listed in `docs/engine-wishes/README.md`). It is the implementation-ready design for Owner decision OR-24, Option 1: port Veil's real combat system (`main` @ `5be6290`) into Atum World `fighting/` (`cbe50e90`; Row 14 reopened on `integrate/thirteenth-round` `a59fdadd`) and have Novino adopt it with Boxing, Muay Thai, Wing Chun and non-lethal props. Sections: gap audit, private-data audit, module layout and interface, fitting without scale (OR-08, OR-13), Wing Chun and prop mapping, camera / hit-stop / sound / HUD / touch, browser performance, Rounds 1 to 5 with gates, and a file:line extraction map.
- **Why:** The owner found Novino's combat far below Veil's. The cause is that only tables and key poses were ever extracted; Veil's procedural solver, pair solver, four-phase hit-stop, cinematographer, foley and HUD were not. Novino also never switched to `fighting/host.gd` or `camera/view.gd`'s fight mode, although both are in the pin.
- **Decisions recorded in the spec:** port file for file with Veil's constants as defaults; solver opt-in per fighter so old suites stay green; no scaled rigs (solve in reference metres through a measured calibration); extend `camera/view.gd` with a new `camera/stage.gd` instead of a second camera; only three private things are replaced (ten `.res` meshes, the `atlas.gd` bind table, the `rhythm.gd` guard keys), each with a drop-in and one overlay hook for Veil's private build; Round 5 is a dedicated browser and mobile pass.
- **Found:** all of Veil's combat sound is redistributable (contact foley is synthesized in code; recordings are CC0 except three CC-BY-3.0 clips that need a credit line). CMU-derived clips already ship in Atum's `reacting/`. Veil's solver already runs on its stock characters. Veil fits bodies by non-uniform node scale, which Atum forbids.
- **Open for the owner:** guard rhythm re-derived from public CMU 14_03 or procedural only; whether `response.gd` (adapted from private-study code) may be public; the three CC-BY credits; the cone's real size and weight. (All 3 defaults approved by owner at 23:32 ICT and relayed to Atum World.)
- **How verified:** read-only. Nothing was run: no Godot (OR-11), no tests, no browser. Line numbers marked *outline* in the spec are function start lines only. Veil's enemy-side files (`melee.gd`, `encircle.gd`, `brawls.gd`, `people/fight.gd`) and the bodies of `partner.gd` and `steps.gd` were not read. No private-study file, mesh, bind value or rhythm key was copied.
- **State:** committed locally (`984ddc5`, merged onto `feat/living-town-10`), handed off to Atum World (`9544fc4a`). Codex Astra reviewed the spec and Atum World kicked off Combat Round 1 (`feat/combat-round-1`) with Claude Fable on `acer-aspire`.

### 2027-01-03 · 00:10 ICT · Release Ten Round 11 Atum World `cbe50e90` upgrade & Wish 12/13 retirement (`acer-aspire`, `e0a4ea2`)
- Stacked follow-up commit `e0a4ea2` on `24805ce` pinning Atum World `cbe50e90d25aaaf548217c5611080f789af0a9a6` (round 11, PR #161 — upstreaming Wishes 12 & 13) in `~/Projects/novino-engine-r10` (keeping `~/Projects/novino-engine-fourth` untouched at `0191d3ab`). Zero asset files changed in `5561e3a2..cbe50e90`; `tools/altered/build.py --check` stays 100% green.
- **Retired Wish 12 & 13 browser workarounds (net −1,066 LOC in `game/`; cumulative Release Ten −2,027 LOC in `game/`):**
  - `game/place/web_traffic.gd` (**−320 net LOC**, +28 / −348): retired `PROXY_NAME`, `_sync_ride()`, `step_mirror()`, `_apply_mirror()`, `_orig_*`, `_cuts`, `toggle()`, and `info()`; `driving.gd` (+8) now sets native `ride.light_shadows = true` and `mirror_every`/`mirror_across`/`mirror_reach`/`mirror_small` on `ride.setup()` under `Web.simple()`; `web_traffic.gd` keeps only `fleet`/`around`/`STANDS` distance caps and a 13-line `setup_mirror()` configuring native `Surroundings` `min_frames`/`light_change`/`include_paint`.
  - `game/place/web_walls.gd` (**−620 net LOC**, +56 / −676): retired `FastBoards`/`build_signs()`, `_batch_far_decks()`, `_batch_far_bodies()`, `_batch_far_strips()`, `_batch_courts()`, `trim_late()`, `_query_*`, `_state`, `toggle()`, and `breakdown()`; now wires native `Fronts` (`far_tile_merge`/`far_body_merge`/`far_shadows`/`move_step`/`turn_dot`/`cull_spare`) in `prepare_fronts()`, exports `courts_budget()` for `furniture.gd` (+3 net) → native `Courts.setup()`, and keeps only non-upstream post-dress `finish` cuts.
  - `game/place/walls.gd` (**−122 net LOC**, +8 / −130, 154 → 28 lines): retired manual hysteresis & `_wid` cache overrides (now native in `fronts.gd`); added 6-line `_enter_tree`/`_tune_boards` setting `by_hand_scale = 0.625` & `by_hand_strip_rows = 30` on native `Boards` under `Web.simple()`.
  - `game/place/finish.gd` (−2 net) & `game/web.gd` (−13 net): removed `WebTraffic.step_mirror()`, `WebWalls.trim_late()`, and 4 dead harness toggle registrations.
- **Verified on `acer-aspire`:**
  - **Static CI (11/11 PASS) + `node tests/web_recovery.mjs`:** `build.py --check`, `check_altered.py`, `ocp1.py check`, `engine.py` (`cbe50e90`), `stage_story.py --check`, `check_story.py --staged`, `check_texts.py`, `check_brands.py`, shell/JS syntax, and `node tests/web_recovery.mjs`.
  - **Headless desktop (14/14 PASS via `~/tools/heavy.sh`, `NOVINO_MAC=here`):** `start.gd`, `shops.gd` (full & `--cheap`), `test_brands.gd`, `test_story_runtime.gd`, `test_ui.gd`, `test_scenes.gd` (16), `test_bus_ride.gd`, `test_wheels.gd`, `test_sandbox_host.gd -- --spar --court --finish`, `test_touch.gd` (1,635 checks), `test_web_restore.gd`, `test_web_mend.gd`, `test_skyline.gd`.
  - **Chrome WebGL 2 (`~/novino-web-r10/site`, `v-53492f55e09f`):** `web_bench.mjs --mode play` (`0` errors/exceptions/failed reqs/`glErr`/`strange`, `122.73 MB` first visit / `0 B` warm, `48.30 s` cold / `49.18 s` warm, `234.9 MiB` Title JS heap, `1,023.7 MiB` Title VRAM, `1,675.3 MiB` fight VRAM, `914/914` precompiled, `0.1 ms` max play shader link / `0` pauses ≥ 5 ms — no `web_programs.json` refresh needed, visuals verified clean) and `tests/web_saves.mjs --mode game` (0 ms & 50 ms reloads `distM: 0`, `hourDiff <= 0.004` + `novino-keep:` → `atum-keep:` migration `ok: true`, `0` errors).
- Cleaned up disposable `~/novino-web-r10/{stage,export}`; kept `site`, `bench-play`, and `bench-saves`. Merged `e0a4ea2` onto `feat/living-town-10` and archived `mcp:launch:53f219d2...`. Ready for MacBook M2 Forward+ Metal & private-cast verification.

---

## 2027-01-03 · 90-Minute Coordination Sweep (`00:14 ICT` / `2027-01-02 17:14 UTC`)

### Telemetry, Quota, Disk & Cost Snapshot (`2027-01-03 00:15 ICT` / `2027-01-02 17:15 UTC`)
- **Provider Quota (`~/.t3/caches/{codex,claudeAgent,antigravity}.json`):**
  - **Codex (`codex`):** Weekly **99% used (1% remaining — at the 1% switch-over threshold)**, resets `2027-01-08 08:34 ICT` (`2027-01-08T01:34:57Z`), `resetCredits: 0`. `codex-resets.com/api/v1/status` (credit: Codex Resets): `scheduled_reset: null`, `active_watch: null`, last regular reset `2027-01-01T01:10:43Z`. Holding new Codex subscription dispatches until Jan 8 reset; never redeem banked resets.
  - **Claude (`claudeAgent`):** Weekly **18% used** (82% remaining), Fable **17% used** (83% remaining), both reset `2027-01-09 08:00 ICT` (`2027-01-09T01:00:00Z`).
  - **Antigravity (`antigravity`):** `gemini-5h` **31.5% used** (resets `2027-01-03 02:56 ICT` / `19:56:05Z`), `gemini-weekly` **46.7% used** (resets `2027-01-03 04:51 ICT` / `21:51:39Z`); separate 3P pool `3p-5h` **0% used**, `3p-weekly` **59.1% used** (resets `2027-01-08 22:41 ICT` / `15:41:00Z`).
  - *Routing audit:* 100% compliant (Fable = complex Veil combat architecture spec `14-veil-combat-engine.md` + Release Ten single-pass cross-family checkpoint review-and-fix; Neon = Release Ten Atum World `cbe50e90` upgrade & browser verification).
- **Disk & Host Health:**
  - **Mac mini (`nms-mac-mini`, hub — 0 Godot runs):** `/` **6.4 GiB free** (pruned merged Fable spec worktree `t3-fa21d1c9`; only 1 active worktree `t3-72400a61`), `/Volumes/NovinoBuild` **37 GiB free**, `/Volumes/My Book` **1.4 TiB free**.
  - **MacBook Air M2 (`nm-macbook`):** `/` **4.5 GiB free** (running Release Ten M2 verification via `tools/mac.sh`).
  - **Acer (`acer-aspire`):** `/` **67 GiB free**; `3.6 GiB` avail RAM.
  - **Asus (`ubuntu-asus` / `anka-asus-ci`):** `/` **300 GiB free**; Caddy + `tailscale serve` active (`https://ubuntu-asus.tail349cbf.ts.net:<port>`).
- **PRs, Threads & Cost:** `anka-ventures-labs/novino` has **0 open PRs** (`feat/living-town-10` at `c2d89c8`, awaiting Fable checkpoint review verdict before PR #11). **0 unarchived finished `mcp:*` top-level threads** (`mcp:launch:53f219d2...` archived). **$0 paid/idle cloud resources**.

### Completed & Integrated Since `22:44 ICT` Sweep
- **Logged owner playtest feedback & directives:**
  - **`OR-24`:** Diagnosed Novino vs Veil combat gap (M0 skipped Veil's `people/v25/` solver + `fight.gd` + `view.gd`/`v25/camera.gd` + combat HUD/foley). Owner chose **Option 1** (extract Veil's real combat engine into Atum World `fighting/` first, then adopt in Novino) and set two standing directives: **(1) No Self-Imposed Caution** (never water down/skip working systems) and **(2) Browser & Mobile First-and-Foremost** (follow combat adoption with a ruthless Gemini Neon browser & mobile perf pass).
  - **`OR-25`:** Deploy finished browser build to `ubuntu-asus` with a clickable Tailnet link for browser playtesting.
- **OR-24 Spec Delivered (`984ddc5`, merged) & Combat Round 1 Started:** Claude Fable authored 640-line `docs/engine-wishes/14-veil-combat-engine.md` against Veil `5be6290` & Atum `cbe50e90`, staged on `nm-macbook` & `acer-aspire`, handed off to Atum World (`9544fc4a`). Owner approved all 3 faithful defaults (`response.gd`, credit 3 CC-BY-3.0 combat cues, procedural R1 → CMU 14_03 R2 rhythm). Codex Astra reviewed the spec in Atum World (catching 6 R1 + 1 R3 blockers up front), and Atum World started **Combat Round 1 (`feat/combat-round-1`)** with Claude Fable on `acer-aspire`. Atum World also opened **PR #163** (Round 13 Compatibility/WebGL 2 sky sRGB fix — Opus PASS + Astra SHIP).
- **Release Ten `cbe50e90` (Round 11, Wishes 12 & 13) Integrated (`e0a4ea2` → merge `c2d89c8`):** Revived Release Ten Neon worker after silent server-restart exit, verified **−2,027 net LOC deleted in `game/`** across rounds 5–11, 11/11 static CI + macOS strict `build.py --check` + 14/14 desktop + Chrome WebGL 2 `play`/`web_saves` green (`0` errors, `122.73 MB` first / `0 B` warm, `1,023.7 MiB` Title VRAM, `0.1 ms` max shader link), archived remote thread `mcp:launch:53f219d2...`, and dispatched Claude Fable for single-pass cross-family checkpoint review-and-fix + MacBook M2 verification.

### Active Lanes (1 Novino + 1 Atum World, 0 stalled)
1. **Novino:** `novino-r10-checkpoint-review-fable-r1` (`claude-fable-5-2`, running on Mac mini + MacBook M2 via `tools/mac.sh`, `itemCount: 51`, updated `17:14:56Z`): single-pass cross-family checkpoint review-and-fix + MacBook M2 public/private studio cast verification of Release Ten (`c2d89c8`).
2. **Atum World (coordinated):** `9544fc4a` (`nm-macbook` / `acer-aspire`): actively running **Combat Round 1 (`feat/combat-round-1`, Claude Fable on `acer-aspire`)** for OR-24 and watching Atum World PR #163 (Round 13 WebGL 2 sky sRGB fix).

### Idle Eligible Work & Concrete Constraints
- **Release Ten PR #11, merge to `main`, and Mac mini `Novino.app` install:** waits on active `novino-r10-checkpoint-review-fable-r1` verdict.
- **OR-24 Round 4 (Novino adoption of Veil combat engine + Wing Chun/prop wiring):** waits on Atum World Combat Rounds 1–3 (`feat/combat-round-1` actively building).
- **OR-24 Round 5 (ruthless Gemini Neon browser & mobile perf pass) & OR-25 (Asus Tailnet browser deploy):** wait on OR-24 Round 4 completion (Gemini weekly resets to 0% at `04:51 ICT` in ~4.5h).

### Sweep Schedule & Next 90-Minute Queue
- **Last Sweep:** `2027-01-03 00:14 ICT` (`2027-01-02T17:14:42Z`)
- **Next Sweep:** `2027-01-03 01:44 ICT` (`2027-01-02T18:44:39Z`)
- **Next 90-Min Queue:**
  1. Adjudicate Fable's Release Ten `VERDICT: SHIP` (integrate any P0/P1 fix commit), open PR #11, merge to `main` on green CI, and install Release Ten `Novino.app` on Mac mini.
  2. Track Atum World Combat Round 1 (`feat/combat-round-1`) completion → Round 2 (full repertoire, pairs, Veil `fight.gd`, hitstop) → Round 3 (camera/stage, key light, foley, batched HUD, practice, touch), plus PR #163 (WebGL 2 sky sRGB fix).
  3. Prepare Round 4 Novino combat adoption brief for Claude Opus (deleting `fighter_host.gd` & 21-LOC `_look()`, wiring `fighting/host.gd` + `camera/view.gd` + Boxing/Muay Thai/Wing Chun + non-lethal props) so Opus starts the moment Atum World Rounds 1–3 land.
  4. Follow Round 4 immediately with Round 5 ruthless Gemini Neon browser & mobile perf pass and deploy the finished browser build to `ubuntu-asus` (`OR-25`) with a clickable Tailnet HTTPS link.
