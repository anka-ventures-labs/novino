# P2 Atum World integration · 31 December 2026

Local candidate `integrate/ocean-park` at `a58c8dfe4078acf531d0c98a0207b20fd9e39497` in `/Volumes/NovinoBuild/atum-integrate`. No remote publication, release or Novino pin change. This branch starts at Ocean Park `b4833ce8eb19c8c16b999f84d1c2cb5ab59a56b0`.

| Merge | Source | Local merge |
| --- | --- | --- |
| 1 | main `bc671a37021f2fcd11e27b855a2eb2e68e9aa06f` | `8b7a60b1` |
| 2 | Veil reusable engines `977a03b8d24077605b527bc938b708e003543adc` | `b3d9a2db` |
| 3 | fighting `ec4ab4c11418c90b2bbc8013c2c9c9eb2546d950` | `26b68bfb` |

## P2.1 Systems · local only

Two commits follow the P2 audit at `42a6a124d490b3be311be34d873595d0a1a1780f`. No pin, build, push, review request or publication. Preserve this local checkout until the parent integration is secured.

- `aa4beac89acf5c75e459572e8ad62c5c47fe7576` fixes backwards finger curl on pm Bip01 and the m01/f01 humanoids. The model-space palm normal is now `normalize(Finger1 × Finger4)` times −1 on the left and +1 on the right, using the wrist-to-knuckle rest vectors. The old signs faced the back of each hand. The measured upper/lower arm bend supplies the rest pole. The posed elbow hinge supplies the neutral palm direction, and the middle knuckle aligns with the forearm. Parent-rest conjugation keeps the same solution on the rotated and normalized skeletons.
- Every clip now bakes at 60 Hz, retaining exact contact samples. Optional pose radians `lr` and `rr` swap when mirrored. Zero is neutral and +π/2 rolls palm up on an elbow-down forward strike. Put `"blend_s": {"wc_inch": 0.05}` at book level. The animation carries the value as metadata. Pass `clip.get_meta("blend_s", default_blend)` to AnimationPlayer.play as its custom blend in the host. This change adds the channels and a synthetic 0.13 s probe. Authoring and reviewing the full Wing Chun clips remain separate.
- `a58c8dfe4078acf531d0c98a0207b20fd9e39497` adds `ride.take(v, opts) -> bool` and `ride.give_up() -> Dictionary`. Supply a live Traffic row, Fleet standing row or stable adapter descriptor `{id, folder, axles, remove}` with optional paint, plate and drive. Adapter removal must detach its controller and reservations and return true, or leave both intact and return false. Use `fleet.claimed` when repopulating. Boarding defaults to 0.6 m/s maximum. The host selects a nearby eligible donor, calls take on foot, then enter. The old vehicle remains parked with a block, reservation, livery and separate id-bound damage. Join Wrecks once. Add `ride.hull_rows()` to the driving hulls. Restore Ride before restoring Wrecks with the selected folder. The starter now follows that order.
- Exterior-only models use chase and wide. A rider sheet selects centreline wheel support, Fleet lateral lean and Scooter contact settlement. Step the close player with `{"how":"astride", "at":ride.car.global_transform, "car":ride.car}` after vehicle motion. Use `ride.anchor(true)` and `"pillion":true` for an available rear seat. The default electric scooter uses estimated 115 kg and 3.5 kW. Provide measured drive values where available. Joined Wrecks bypasses four-wheel flight for bikes. Connect `ride.fell(at, kick)` to the host fall controller once, converting world delta-v to impulse by rider mass. The host still owns approach, jacking consequences, mount transitions, ragdoll and recovery.

### P2.1 verification

Final serial Godot 4.7.2 headless pass with Dummy audio, no prior Godot PID before each of the four requested launches, and HOME, CFFIXED_USER_HOME, XDG and temporary data under `/Volumes/NovinoBuild/tmp/lane-a`. Earlier focused passes also ran alongside the existing interactive window after memory checks. No graphical judgement, full parallel suite, package or real-place walk-through.

| Check | Result |
| --- | --- |
| `python3 tests/circles.py` | PASS, 42 modules in 3 layers, zero cycles or later dependencies, 3 dynamic names unfollowed, 17 invented faults detected |
| `anka_fighting.gd` | ANKA FIGHTING OK, 39 production clips plus one roll probe per rig, 169–177 ms. Both hands checked at fists, block, jab, cross and hook. Old code failed the curl check. A deliberate π wrist inversion was rejected on all three rigs |
| `anka_take_ride.gd` | ANKA TAKE RIDE OK. Right-hand town kept both dents, paint and plate through same-model swap and reload, then exercised VF 9 and EC Van. Left-hand shared fleet went VF 7 → VinBus → Evo200, 40.08285 km/h and 0.17685 rad bank. Verified stream return, seated reload, pillion, grip and foot fits including Klara S and Theon S, scuff and one fall handoff |
| `anka_line.gd`, `anka_gameplay.gd` | ANKA LINE OK, 62 checks. ANKA GAMEPLAY OK |
| Additional focused checks during development | Ride, player, bike (8), street life, wrecks and script scan (313 scripts, 108 shaders) passed. Street life printed its fixture warnings for palette limits and invalid inheritance. Shell syntax and diff whitespace passed |

## P2 resolution and audit

Main conflicted in 66 files. Both later merges applied cleanly. The final commit records the audit fixes. Compared the combined tree separately with both parents, including public methods, model folders and test registration. No paths deleted from either parent. The combined shelf contains 26 car and 7 bike sheets, including 16 VinFast car and 5 VinFast bike sheets.

- The Ocean Park `finish`, `paving`, `lagoon`, bike assets, mid and far binaries, `tools/vehicles/far.py` and `tools/play/engine.py` match their original pin. The latter keeps v2 `fill`. The six binary resolutions kept Ocean Park’s matching skins for defender_110, model_y, porsche_930, volvo_s90, vw_t1 and wrangler_jk. Rebuilding those expensive meshes on an 8 GiB host shared with the play lane was deferred. The default Python lacked NumPy. The test environment was provisioned separately on the external disk. Main's additional plain files remain, while Distant uses Ocean Park’s mid/far levels and shadow hulls. Existing callers of main's separate plain-mesh helpers need that distinction when migrating.
- `streets/fleet.gd` retains riders, bus doors, parked rows and sparse updates, and cedes flying vehicle transforms to the free chassis. `traffic.gd` combines incremental `stand(bodies, more)` with a parking list and stopped wreck handling. Network retains incremental searches and main's multi-start route solver. `town.gd` combines grouped local sections, prefetch and streaming. Remote sections keep their original names.
- `ride.gd` retains injected traffic, empty models, bonnet and legacy saves alongside named views, automatic doors, parking and in-flight recovery. For wrecks, the starter passes both `traffic` and `fleet` from Life. Life draws and calls `think(..., false)`. Ride steps the simulation with pedestrians once per tick. Hulls and Wrecks read the same model array. Keep that ownership in the Novino adapter.
- `vehicles/car.gd` retains cabin inheritance, bus displays, steering forks and side stands alongside crumple interpolation, wheel displacement, free chassis and loose doors. `wreck.gd` keeps main’s deformation solver and adds folder inheritance and full-body bounds from the light mesh. The root surroundings module owns the mirror exclusion layer. Shared mesh export preserves shore precision and reads both index widths. Tests exercise both traced walls and shop naming.
- Compared main's player script, player assets, journey line and trip, shutter, reacting and weapons with the candidate. Compared the added Veil engines and fighting tree with their respective source commits. All those paths matched. The shared module README registers all 42 modules.

## P2 verification at `42a6a124`

Ran Godot 4.7.2 stable `ed1daf0bf` with `--headless --audio-driver Dummy --no-header` serially, checking `pgrep -x Godot` before each launch. Set HOME, CFFIXED_USER_HOME, XDG paths and temporary files under `/Volumes/NovinoBuild/tmp` for these runs. The linked engine worktree and dependencies are on the external volume. Git's common metadata and this required Novino handoff still use their original repositories.

| Check | Evidence |
| --- | --- |
| Final HEAD, `python3 tests/circles.py` | PASS, 42 modules in 3 layers, zero cycles or later-layer dependencies, 3 dynamic names unfollowed, all 17 invented faults caught |
| Final HEAD, `anka_fighting.gd` | ANKA FIGHTING OK, flat 1 v 4 and two NPCs on a 6° slope, 39 clips per rig in 138–141 ms |
| Final HEAD, `anka_line.gd`, `anka_gameplay.gd`, `anka_spatial.gd` | ANKA LINE OK (62 checks), ANKA GAMEPLAY OK, ANKA SPATIAL OK |
| Final HEAD, `anka_streets.gd`, `anka_vehicle.gd`, `anka_car.gd` | ANKA STREETS OK, anka vehicle passed, ANKA CAR OK. Both traffic directions and joined blocks exercised. The intentionally missing land fixture warns as expected |
| Final HEAD, `anka_scripts.gd` | ANKA SCRIPTS OK, 313 scripts and 108 shaders. Shell syntax and diff whitespace checks passed |
| Additional checks during assembly | Passed trip (81), parking (73), ride, player, street life, lot, bike, scooter contact (7), VF 7 rig, wrecks, planting and fronts. The ride fixture reports one shoulder-camera wall sample on the right-hand town within its test limit. All three driving views reported zero |
| Builder fixtures | Python streets, fronts, planting (11 plants, 3 shores, 60 wood checks) and scanned plants (5 kinds) passed |

The 83 kJ rear-impact test initially exceeded its upper bound by 0.57 mm. A separate probe reproduced 185.57 mm in both Ocean Park and the merged solver. Halving the sample spacing on long triangles of the same mesh gave 183.39 mm and the unchanged wreck test passed for both towns. This adds work to the first cached shape build. Other fixes included the cabin loader, mirror exclusion, paint shader name collision, parked shadow cache, plant mesh index widths, shore precision and grouped town loading. Temporary faulty copies of the new tests failed on duplicate traffic stepping, a copied model array and a wall missing from inline blocks.

## Before pinning

Keep P0 and the Hanoi modules pinned. Run the full Atum suite on a host where its parallel Godot jobs are appropriate. Check live cameras, lighting, buses, parking, player boarding, rider handling, collisions, saves and packaged forms in both places. This session ran focused serial headless checks only. The full harness launches concurrent processes and cleans up recursively. No real-place build or visual review was run here.

When publication is authorized, test the pushed candidate from a separate disposable consumer and run Hanoi's checks and Ocean Park walkthrough under §2.2 of ARCHITECTURE_PLAN.md. The candidate command needs the full SHA reachable from the named remote branch. After upstream landing, pin the actual main commit, add the required walker and player assets, verify `landed`, rebuild changed packs and retest. Keep the current local Atum checkout until handoff is secured.

## P2.2 Systems · local only

Atum World `integrate/ocean-park` advanced from `a58c8dfe4078acf531d0c98a0207b20fd9e39497` to `89b9273e2593d8228b172d1cb5ba143cbd1fcc6b` in `/Volumes/NovinoBuild/atum-integrate`. Novino handoff base `5880f79261b3671ec07cf21af2863f3da5787bcc`. Preserve both local commits. No pin change, push, PR, CI or deployment.

- **Staging** (Things). Add `staging/cinema.gd` to the viewport. Call `play(scene, factory, frame, resolve, controls = null) -> bool`, then `tick(dt)`. Supply `factory(tag, descriptor) -> Node3D` returning a fresh unparented actor, `frame(place_id) -> Transform3D` and `resolve(token) -> String`. Use `{place, cast, shots}` with `put/go`, `cam`, optional `insert: {at, cam}` and `says: [[tag, token, seconds]]` (seconds optional). Bind `mark(kind, row)` for animation and cues. Draw `speaker/words/caption` above the bars and curtain. Call `refresh()` on language change. Keep the clock and skip handler outside controls. Bind double press to `request_skip()` and direct skip to `skip()`. Commit the transition once on `finished(skipped)`. `abort()` only tears down. The shot grammar comes from Veil's game cinema. The independent `staging/light.gd` rig uses `new(mask)` and `aim(camera, focus, strength)`. Enable with scene `night` or `light_mask`. No private study code or assets.
- **Cooling and steam** (G-V3). Before `wrecks.join(ride)`, set `living = true` and `blunt_stall_joules = 450` for the tested gag (estimate, default disabled). Each blunt hit of at least 60 J contributes up to half the threshold. Three 150 J hits stall with `mortal = false` and no puncture. `wrecks.electric(folder)` can override the sheet flag, which defaults to true. Rider sheets bypass the circuit. One `ride.step(dt, wish)` per physics tick then `wrecks.sync(ride)` handles cooling, lane limits, adaptive shell handoff and visible white steam. Never tick the shared loop again. Standalone `vehicles/steam.gd` uses `vent(loop, car.global_transform)`. Save Ride and Wrecks together, restore Ride first with matching rules, then `wrecks.restore(damage, ride.folder)`. Repair with `wrecks.heal(id)`.
- **Pursuit** (G-H1). Save `state()`, then `restore(data)` with the same rules for peak, duration, remaining time, outfit descriptions, marked outfit and wanted seconds. Missing fields reset. The host saves pursuing actors and assignments.
- **Trip** (G-J1). `format_money(amount)` groups whole digits only. Set `currency` to `{"symbol":"₫","minor_unit":1,"decimals":0,"suffix":true,"group":"."}` for `500.000 ₫`. Grouped suffixes get a space. Omitted or empty group preserves legacy output.

Serial Godot 4.7.2 stable `ed1daf0bf`, headless with Dummy audio and no header. Checked Godot PIDs and acquired the shared lock for each launch. Home, caches and test files used `/Volumes/NovinoBuild/tmp/lane-a2`.

| Check | Result |
| --- | --- |
| `python3 tests/circles.py` | PASS, 43 modules in 3 layers, zero cycles or later dependencies, 3 dynamic names unfollowed, 17 invented faults detected |
| `anka_staging.gd` | ANKA STAGING OK, pier handover and dolly, night lineup of five, overhead insert, live translation, mid-line skip and teardown |
| `anka_steam.gd` | ANKA STEAM OK, EV and bus, side scrape, lane and flight, traffic, parked swap, blunt stall, white-only plume, reload and repair. Bus nose 5.273 m, crush 0.631 m, puncture 0.884 |
| `anka_gameplay.gd`, `anka_trip.gd` | ANKA GAMEPLAY OK, ANKA TRIP OK (89 checks) |
| `anka_take_ride.gd`, `anka_fighting.gd` | ANKA TAKE RIDE OK, 40.08285 km/h and 0.17685 rad lean. ANKA FIGHTING OK, 39 clips per rig in 156.574–168.764 ms |
| `anka_scripts.gd`, `anka_cooling10.gd`, `anka_street_flight.gd` | PASS, 316 scripts and 108 shaders. Both extra suites passed. Shell syntax and diff whitespace passed |
| Negative controls | Old money formatting failed. Injected cast descriptor, frame, controls restoration, stall accumulation, double thermal tick and outfit faults all failed. Restored suites passed |

Additional `anka_street6.gd` failed the same three missing bumper-cover assertions on the starting and changed code. The Model Y paint mesh has 79,103 triangles and the fascia split expects 109,201. Resolve this separately before pinning. No rendered lighting, plume or motion review, full parallel suite, packaged consumer or real-place run.
