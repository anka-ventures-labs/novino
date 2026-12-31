# P2 Atum World integration · 31 December 2026

Local candidate `integrate/ocean-park` at `42a6a124d490b3be311be34d873595d0a1a1780f` in `/Volumes/NovinoBuild/atum-integrate`. No remote publication, release or Novino pin change. This branch starts at Ocean Park `b4833ce8eb19c8c16b999f84d1c2cb5ab59a56b0`.

| Merge | Source | Local merge |
| --- | --- | --- |
| 1 | main `bc671a37021f2fcd11e27b855a2eb2e68e9aa06f` | `8b7a60b1` |
| 2 | Veil reusable engines `977a03b8d24077605b527bc938b708e003543adc` | `b3d9a2db` |
| 3 | fighting `ec4ab4c11418c90b2bbc8013c2c9c9eb2546d950` | `26b68bfb` |

## Resolution and audit

Main conflicted in 66 files. Both later merges applied cleanly. The final commit records the audit fixes. Compared the combined tree separately with both parents, including public methods, model folders and test registration. No paths deleted from either parent. The combined shelf contains 26 car and 7 bike sheets, including 16 VinFast car and 5 VinFast bike sheets.

- The Ocean Park `finish`, `paving`, `lagoon`, bike assets, mid and far binaries, `tools/vehicles/far.py` and `tools/play/engine.py` match their original pin. The latter keeps v2 `fill`. The six binary resolutions kept Ocean Park’s matching skins for defender_110, model_y, porsche_930, volvo_s90, vw_t1 and wrangler_jk. Rebuilding those expensive meshes on an 8 GiB host shared with the play lane was deferred. The default Python lacked NumPy. The test environment was provisioned separately on the external disk. Main's additional plain files remain, while Distant uses Ocean Park’s mid/far levels and shadow hulls. Existing callers of main's separate plain-mesh helpers need that distinction when migrating.
- `streets/fleet.gd` retains riders, bus doors, parked rows and sparse updates, and cedes flying vehicle transforms to the free chassis. `traffic.gd` combines incremental `stand(bodies, more)` with a parking list and stopped wreck handling. Network retains incremental searches and main's multi-start route solver. `town.gd` combines grouped local sections, prefetch and streaming. Remote sections keep their original names.
- `ride.gd` retains injected traffic, empty models, bonnet and legacy saves alongside named views, automatic doors, parking and in-flight recovery. For wrecks, the starter passes both `traffic` and `fleet` from Life. Life draws and calls `think(..., false)`. Ride steps the simulation with pedestrians once per tick. Hulls and Wrecks read the same model array. Keep that ownership in the Novino adapter.
- `vehicles/car.gd` retains cabin inheritance, bus displays, steering forks and side stands alongside crumple interpolation, wheel displacement, free chassis and loose doors. `wreck.gd` keeps main’s deformation solver and adds folder inheritance and full-body bounds from the light mesh. The root surroundings module owns the mirror exclusion layer. Shared mesh export preserves shore precision and reads both index widths. Tests exercise both traced walls and shop naming.
- Compared main's player script, player assets, journey line and trip, shutter, reacting and weapons with the candidate. Compared the added Veil engines and fighting tree with their respective source commits. All those paths matched. The shared module README registers all 42 modules.

## Verification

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
