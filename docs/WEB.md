# Browser Version of *Novino* (WebGL 2 / Compatibility)

*Novino* runs in a desktop browser using Godot 4.7.2's single-threaded WebAssembly export and the WebGL 2 / Compatibility renderer (`gl_compatibility`), requiring no cross-origin isolation (`SharedArrayBuffer` / COOP / COEP).

**Public cast only.** `tools/web.sh` always clears `ATUM_HUMANS` and `NOVINO_PRIVATE` and refuses to write inside the repository. The local server always binds strictly to `127.0.0.1`. Nothing is uploaded or deployed.

---

## Build, Run, and Verify

### Prerequisites
- Godot 4.7.2 Standard + Web export templates (`4.7.2.stable`, `web_nothreads_release.zip`)
- Node.js 20+ (22+ recommended for built-in WebSocket in `tools/web_bench.mjs`)
- Python 3
- Atum World engine checkout (`NOVINO_ATUM_LOCAL`, pinned to the commit in `atum.lock.json`, `cbe50e90` since release ten round 11)
- Public town/vehicle/cast base assembled via `sh tools/mac.sh base` (`~/novino-run/base` or `NOVINO_BASE`)

### One-command build, publish, and serve

Run from the repository root:

```sh
# Build desktop WebGL 2 page, publish outside repo (~/novino-web/site), serve on 127.0.0.1:8070
sh tools/web.sh

# Build and publish only (no server)
sh tools/web.sh --build-only

# Serve an already-published folder on loopback
sh tools/web.sh --serve-only --port 8070

# Mobile ETC2/ASTC build (1 MiB chunks, pack.mjs --mobile, publish.mjs --shared)
sh tools/web.sh --mobile --build-only
```

Options:
- `--out FOLDER`: output directory outside the repository (defaults to `~/novino-web` for desktop, `~/novino-web-mobile` for `--mobile`).
- `--port N`: loopback port on `127.0.0.1` (default `8070`).
- `NOVINO_ATUM_LOCAL`: path to the Atum World checkout providing `addons/anka_world/display/simple_files.gd`, `tools/play/package_mac.py`, and `tools/play/web/*`.
- `GODOT`: path to the Godot 4.7.2 binary.

`tools/web.sh` reuses Atum World's browser toolchain directly rather than copying it:
1. Stages locked EN/VI story files (`tools/stage_story.py`) and assembles a disposable project copy in `$OUT/stage` using hardlinks to `$BASE`.
2. Configures the Web preset (`tools/web_preset.py`) with Atum World's `tools/play/web/shell.html`.
3. Rewrites shaders in the disposable copy for linear-in-Compatibility rendering (`addons/anka_world/display/simple_files.gd`), runs `godot --import`, and verifies asset completeness (`tools/play/package_mac.py --check Web`).
4. Exports the single-threaded Web release (`--export-release Web`), copies foundation scripts (`renderer.js`, `ahead.js`, `horizon.js`, `courier.js`, `steady.js`, `shelf.js`) and `tools/web_head.js` (`novino-web.js`), slices and Brotli-compresses packs (`tools/play/web/pack.mjs`), and publishes versioned immutable assets (`tools/play/web/publish.mjs`).

### Automated verification and benchmarking (Linux & macOS)

`tools/web_bench.mjs` is a self-contained Node + Chrome script with no hardcoded machine paths. It serves any published folder on an ephemeral `127.0.0.1` port, launches headless Chrome on the real GPU (Metal on macOS, NVIDIA EGL/X11 on Linux), and cleans up both Chrome and the server on exit:

```sh
# Full gameplay check (EN/VI title, branding/icons, prologue, street day/18:30, fight, scooter, car, lake, rain, shop, lobby, save/reload/continue)
node tools/web_bench.mjs --page /path/to/site --out /path/to/out --mode play

# Capture the 10 matched 1280x720 views (tests/web_views.json)
node tools/web_bench.mjs --page /path/to/site --out /path/to/out --mode views

# Measure steady frame times, CPU thread time, draws, triangles, and pass leave-outs (vsync off)
node tools/web_bench.mjs --page /path/to/site --out /path/to/out --mode measure --vsync-off --rounds 3

# Run play + views + measure in one browser launch (saves extra cold shader builds)
node tools/web_bench.mjs --page /path/to/site --out /path/to/out --mode all --vsync-off --rounds 3

# Verify browser save persistence across 50+ immediate/busy/pagehide reloads and deletions
node tests/web_saves.mjs --mode fixed --out /path/to/out
```

Pass `--chrome /path/to/chrome` or `--probe /path/to/probe.js` if not auto-detected. On Linux without a display server, prefix with `xvfb-run -a -s "-screen 0 1280x720x24"`.

---

## Architecture: Single Browser Boundary (`game/web.gd`)

All browser / Compatibility renderer decisions live behind `game/web.gd` so Forward+ desktop rendering and desktop tests remain unchanged:

- `Web.in_browser()` (`OS.has_feature("web")`) and `Web.simple()` (`RenderingServer.get_current_rendering_method() == "gl_compatibility"`).
- `Web.threaded()` (`not _browser`): single-threaded Web exports have no background worker threads, so `WorkerThreadPool` workloads in `main.gd`, `skyline.gd`, `lobby.gd`, `shopfronts.gd`, `taught.gd`, and `people/stock.gd` run incrementally per frame instead of blocking or spawning stalled worker tasks.
- `Web.adapt_shader(code)` and `Web.patch_shader(code, pairs)`: converts runtime-authored shaders (`wardrobe.gd`, `arena.gd`, `wheels_props.gd`) via `display/simple.gd` and lets `turf.gd` patch shaders already rewritten by `display/simple_files.gd`. (`textureQueryLod` in `planting/lawn.gdshaderinc` and `anka_bills()` unrolling in `fronts/front.gdshaderinc` are native upstream since Atum World `5561e3a2`.)
- `Web.make_keep(path, version, upgrade)`: returns native Atum World `interface/keep.gd` (which ships synchronous `localStorage` mirror `atum-keep:` + `window.atumSyncFS` since round 8), after running a 1-time `migrate_keep_storage()` pass that copies any pre-Release-10 `novino-keep:` keys into `atum-keep:` when the destination key does not already exist.
- `Web.can_quit()`: hides the Quit button in `game/ui/menu.gd` on Web.
- `Web.safe_text(text)`: replaces the 4 UI glyphs absent from bundled fonts (`◀ ▶ ↔ ★` -> `< > — *`) on Web where no system font fallback exists. All English and Vietnamese letters and diacritics (and `· — ’ • … ₫`) are covered natively by `be-vietnam-pro`.
- `Web.progress()`, `Web.ready()`, `Web.sync_language()`, `Web.default_language()`, `Web.on_page_hide()`: drive `shell.html`'s loading bar, bilingual page strings (`tools/web_head.js`, synced to F8 / Settings language), audio unlock hint, and `pagehide` / `beforeunload` autosave flush to IndexedDB (`user://`).
- `Web.attach_harness(main)`: opt-in `?harness=1` JS bridge used only by `tools/web_bench.mjs` for deterministic camera views, gameplay checks, and pass leave-out toggles.

### Branding and Icons
- `game/ui/icon.png` (256×256 PNG) uses the exact 480×480 crop of `game/ui/pier.png` (offset 704 left, 226 top) as the Mac app (`tools/mac_app.sh` remains untouched).
- `config/icon="res://ui/icon.png"` and `boot_splash/image="res://ui/pier.png"` in `game/project.godot` ensure `index.icon.png`, `index.apple-touch-icon.png`, and `index.png` show only *Novino* imagery with zero Godot branding.

### Compatibility Renderer Fixes Applied
- **Depth of beams, halos and spray:** since release nine these are Atum World's own (`roadside/beams.gdshader`, `roadside/halo.gdshader`, `weather/spray.gdshader`), which read the depth of the simple renderer rightly by themselves. Our copies with the same mend are gone.
- **Blades on lawns & skyline reflections:** since Release Ten (Atum World `5561e3a2`, rounds 6 & 7), `planting/lawn.gdshaderinc` uses `ANKA_SMALLER` natively and `environment/skyline.gd` natively selects `Image.FORMAT_RGH` on `gl_compatibility` with `parts = 8` when single-threaded (`game/place/skyline_web.gd` deleted).
- **Near building walls (`anka_bills`):** unrolled natively in `fronts/front.gdshaderinc` since round 8 (`Web.mend_fronts()` and `walls.gd:_worded()` retired; `tests/test_web_mend.gd` guards the upstream shader).
- **Browser saves:** native in `interface/keep.gd` since round 8 (`game/place/keep_web.gd` deleted; `game/web.gd:migrate_keep_storage()` preserves pre-Release-10 `novino-keep:` saves on upgrade).
- **Outdoor, traffic & wall WebGL 2 budgets:** `lakes.ripple_octaves` / `sky_rays`, `Spread.lay(..., shadow_mesh, shadow_block)`, `Grove` `variants` / `far_shadows` / `min_shadow_height` (via `WebTrim.WebGrove`), and `lawn`/`tufts` parameters became native in round 8 (`5561e3a2`, shrinking `game/place/web_trim.gd` from 412 to 44 lines). In round 11 (`cbe50e90`, PR #161), Wishes 12 & 13 landed upstream too: `ride.light_shadows`, `car.open()` mirror throttling, `Surroundings` `min_frames`/`light_change`/`include_paint`, `Fronts` far merging / shadow toggle / hysteresis / `_wid` cache, `Boards` GPU-merged strips (`by_hand_scale`/`by_hand_strip_rows`), and `Courts.setup()` spatial batching (`batch_cell`/`shadow_reach`) retired a further **−1,066 net LOC** across `web_traffic.gd` (`−320`), `web_walls.gd` (`−620`), `walls.gd` (`−122`), `finish.gd`, and `web.gd`, leaving only non-upstream `fleet`/`around`/`STANDS` caps and post-dress `finish` cuts.
- **Paving runtime emission conversion** (`game/web.gd:patch_shader()`): until release eight `turf.gd` put `EMISSION` into `laid.gdshader` after `simple_files.gd`. Since release nine these lines are the engine's own (`wet_film`, `detailed_lawns` and others), and `simple_files.gd` turns them with the rest. For text that we still put in, `patch_shader()` appends `EMISSION = anka_to_screen(EMISSION);` so ground bounce and wet reflections stay in the same tonal space as Forward+.
- **Sound-unlock banner placement** (`tools/web_head.js`): repositions `#sound` to top-center (`left: 50%; transform: translateX(-50%)`) so it never overlaps the top-right HUD clock/wallet/heat cluster or top-left mission box.
- **Web project settings** (`game/project.godot`): `renderer/rendering_method.web="gl_compatibility"`, `anti_aliasing/quality/msaa_3d.web=0`, `anti_aliasing/quality/screen_space_aa.web=0`, `audio/general/default_playback_type.web=0` (Stream), `audio/driver/output_latency.web=130`.
- **Engine wish patch**: `docs/engine-wishes/05-lawn-texturequerylod.patch` (based on `origin/integrate/fifth-round`) fixes `textureQueryLod` in `addons/anka_world/planting/lawn.gdshaderinc`.

### Touch Controls & Mobile Browser
- Merged `origin/feat/living-town-7` (`65dbec8`: full two-thumb touch controls, `game/place/fingers.gd`, `game/place/actions.gd`, and bilingual EN/VI touch strings; see `docs/TOUCH.md`).
- **On-screen keyboard:** `html/experimental_virtual_keyboard=true` is enabled in `game/export_presets.cfg` so focusing the player-name `LineEdit` on mobile browsers raises the system keyboard.
- **Auto-enabling touch on phones:** `game/web.gd:starts_with_touch()` (called by `game/place/fingers.gd:starts_with_fingers()`) switches the UI into touch layout before the first tap when running on `mobile`/`web_android`/`web_ios`, on any browser reporting `is_touchscreen_available()` with `(pointer: coarse)`, or on a `--mobile` web export (`window.atumMobile || window.novinoMobile`). Desktop browsers stay on mouse + keyboard until touched.
- **Mobile build path:** `sh tools/web.sh --mobile --build-only` switches `export_presets.cfg` to ETC2/ASTC (`for_mobile=true`), sets `window.novinoMobile = true` (which enables `shell.html`'s phone layout and `shelf.js` IndexedDB storage), packs 1 MiB pieces via `pack.mjs --mobile`, and publishes via `publish.mjs --shared`.

### Water Reflections in the Simple Renderer
In *Novino*, water reflections have three tiers. Since release nine all of them are Atum World's own: `environment/mirror.gd`, `environment/skyline.gd` and `lagoon/still.gdshader` (`open_air()` is `anka_water_open_air()` there). `game/place/ground.gd` only turns them on. The file names below are those of release eight:
1. **Sky-only fallback** (if `skyline` texture is absent/incomplete): `water.gdshader:open_air()` integrates 5 rays of `anka_atmosphere` / `anka_sky` plus Cox–Munk sun/moon glint. Zero extra render passes, cheapest option, but the lake looks like a pale featureless sheet with no reflected shoreline or towers.
2. **Skyline silhouette + analytical lamp streaks** (active in `--middle` and WebGL 2): `game/place/skyline.gd` projects nearby building footprints into a 256×1 `RG16F` horizon profile (`skyline`, tangent height + distance) plus a 512×1 `RGBA32F` `filter_nearest` lamp table (`lamps`, plus 256×1 `over_streets` for wet roads), updated incrementally only when the camera moves 10 m (`_houses_spread`) or 2.5 m (`_lamps_spread`). Zero extra 3D render passes; `open_air()` blends the shaded/hazed town silhouette under the sky and adds analytical lamp streaks at night. This matches desktop `--middle` water closely while keeping lake-shore water draw cost to a single pass.
3. **Planar reflection viewport (`game/place/mirror.gd`, `--full` desktop only)**: renders the entire town a second time upside-down into a half-resolution HDR `SubViewport` (`use_hdr_2d = true`, excluding `MIRROR | SMALL | INSIDE` layers). Gives crisp inverted palms and buildings in the lake, at the cost of a full second scene geometry + shadow/lighting pass (roughly +35–60% frame time and an extra HDR framebuffer, disabled in `--middle` and WebGL 2).

### Atum World Fourth-Round Web Tools (`integrate/fourth-round`, `921c6bd3`)
Tested from a detached worktree (`~/Projects/novino-engine-web-r4`) against our published build:
- `renderer.js?checkUnits=1`: ran cleanly in Chrome WebGL 2 on the full *Novino* scene (`unitCheck: true`, `unitClashes: []`, `strange: 0`, `brokenShaders: 0`) — zero sampler-type clashes on any texture unit.
- `publish.mjs --budget 100MB`: cleanly refused publishing before writing any files (`Publish refused: first visit transfers 373.56 MB (budget 100.00 MB, 273.56 MB over)`).
- `pack.mjs --plain-scripts` / `--budget` / `--vram-budget` / `--coverage`: inspected and ready for the follow-up asset-cutting workers once `parts/` volume configs are authored.

---

## Asset Size & First-Visit Breakdown

### Unpacked Stage vs Published Transfer Size

Total first-visit payload (desktop WebGL 2 build, public cast only, single monolithic `index.pck` before volume splitting):
- **Stage assets (`~/novino-web/stage`, excluding `.godot`):** ~511 MB
- **Exported `index.pck` + `index.wasm` + support files:** ~551 MB unpacked (`index.pck` ~510 MB, `index.wasm` 39.5 MB)
- **Brotli-compressed transfer (first visit):** ~373 MB (`index.wasm.br` 7.6 MB + 31 × `index.pck.*.br` ~365 MB)

### Largest Folders & Files (Unpacked)

| Directory | Unpacked MB | Notes |
| --- | ---: | --- |
| `assets/cars/` | 136.62 | 21 vehicles (`body.glb.bin` + 21.10 MB `cabin.glb.bin` + 4.98 MB interior `scans/`) |
| `data/pictures/` | 99.72 | 64 pre-packed BPTC (BC7) textures & `Texture2DArray`s |
| `assets/cast/` | 63.17 | 20 cast members (`46.59 MB` `.cast.bin` + `15.64 MB` `.webp.bin` + `0.93 MB` `guests/`) |
| `data/finish/` | 39.12 | `fronts/records.bin` (21.08 MB), `near.bin` (3.74 MB), `seams.bin` (3.43 MB), `sky.bin` (3.36 MB), `plants.bin` (3.06 MB) |
| `assets/plants/` | 29.19 | `street/far_n.bin` (4.24 MB), `far.bin` (1.62 MB), palm/tree `.glb.bin` & leaf/bark textures |
| `assets/people/` | 25.55 | `lookout/` motions (13.41 MB), `players/` rigs (4.20 MB), `rocketbox/` (3.18 MB), `summer_1..8` crowd (4.76 MB) |
| `assets/bikes/` | 25.04 | 8 scooters/motorbikes (`3.35–3.75 MB` each) |
| `data/town/` | 22.40 | 2,089 section `.bin` files (12.16 MB) + `levels.bin` (4.58 MB) + `buildings.json` / lanes |
| `assets/finish/` | 16.67 | `common/` scans (9.88 MB) + `tropical_city/` (6.79 MB) |
| `data/ground/` | 9.46 | `near.bin` (3.74 MB — byte-identical duplicate of `data/finish/near.bin`), `shores.glb.bin` (2.23 MB), `lawn.bin`, `plants.bin` |
| `addons/anka_world/` | 7.90 | Engine scripts, shaders, audio impact kit |
| `assets/sounds/` | 7.41 | `everyday/sounds.bin` (7.36 MB) |
| `assets/lobby/` | 5.47 | `lobby.bin` (TechnoPark interior — only needed in late story / lobby visit) |
| Other (`scans`, `skies`, `walkers`, `plates`, `sand`, `data/*.json`, `place`) | ~23.3 | Misc data, scans, skies, plates, scripts |

**Key structural bloat findings (before any optimization):**
1. **129 raw source texture files (32.91 MB)** remain in `index.pck` even though their pre-packed BPTC copies are already in `data/pictures/` (99.72 MB).
2. **`data/finish/near.bin` and `data/ground/near.bin` are byte-identical (3.74 MB duplicated).**
3. **21.10 MB of `assets/cars/*/cabin.glb.bin` + 4.98 MB interior `scans/`** are bundled for all vehicles, even though AI traffic cars never render interiors.
4. **Top single files:** `data/finish/fronts/records.bin` (21.08 MB), `veryfast_7/body.glb.bin` (12.31 MB), `data/pictures/efea19f6...bin` (10.70 MB, 8×1024² BPTC array), `model_y/body.glb.bin` (10.48 MB), `veryfast_8/body.glb.bin` (8.71 MB), `data/pictures/2c92daa9...bin` (8.23 MB), `data/pictures/c6a28bd1...bin` (8.02 MB), `veryfast_9/body.glb.bin` (7.73 MB), `data/pictures/11056f42...bin` (7.39 MB), `assets/sounds/everyday/sounds.bin` (7.36 MB).

### What the Title and Prologue Actually Need (~140 MB unpacked / ~95 MB compressed)

- **Required at Title + Prologue (`open_eighteen`):**
  - Engine + game scripts + UI + `pier.png` + `icon.png` + `everyday/sounds.bin` (~19 MB)
  - Core town metadata + pier/S1–S2 town sections (`~30%` of `data/town` + `data/finish` + `data/ground` without duplicate `near.bin`, ~55 MB)
  - Shared ground/wall/plant `data/pictures/` without raw duplicates (~50 MB)
  - 5 prologue cast members (`player`, `nam`, `khanh`, `duc`, `chu_hung`: 10.12 MB) + uniform clothing (~3 MB)
  - 1 scooter (`veryfast_e200`, 3.64 MB) + at most 1–2 traffic cars (~12 MB)
- **Deferrable to lazy `parts/` volumes (~355 MB unpacked / ~255 MB Brotli saved on first visit):**
  - 19–20 non-prologue cars (`~125 MB`, including `21.1 MB` cabins)
  - 7 non-prologue bikes (`~21.4 MB`)
  - 15 non-prologue cast members (`42.94 MB`) + non-uniform outfits (`~6 MB`)
  - `assets/people/lookout/` (`13.41 MB`) + `assets/lobby/lobby.bin` (`5.47 MB`)
  - Raw source duplicates covered by `data/pictures/` (`32.91 MB`) + duplicate `near.bin` (`3.74 MB`) + unused `assets/finish/tropical_city/` (`6.79 MB`, verify before stripping)
  - Distant district town sections & non-prologue shop interior textures (~100 MB)

---

## Live Verification, Matched Views & Measurements

### Matched 10-View Comparison: Forward+ (`--middle`) vs Chrome WebGL 2 (GTX 1650, 1280×720)

Reference captures: `~/novino-web/matched/forward_plus/*.png` (Godot 4.7.2 Forward+, `--middle --play`, 1280×720) vs `~/novino-web/matched/web/views/*.png` (Chrome 159 WebGL 2 on NVIDIA GeForce GTX 1650, `tests/web_views.json`, same hour/camera/FOV). Every pair was inspected side-by-side:

| View (`tests/web_views.json`) | Verdict | What matches | What differs & why |
| --- | --- | --- | --- |
| `title-pier` (17:22) | **Close match** | Pier planks, rope rails, string lights, palm silhouettes, pink far towers in haze, red-brown resort facades across lake, peach-to-blue water skyline reflection (`FORMAT_RGH` fix). | Forward+ has slightly warmer HDR sun-side bloom; Compatibility runs LDR glow without HDR bloom. |
| `lagoon-beach` (09:30) | **Near-identical** | Sculpted beach sand footprints (`sand_relief`), thatched huts, loungers, people, lush foreground grass/tufts, turquoise lagoon water with skyline reflection. | No MSAA/SSAA on Web (`msaa_3d.web=0`); fine palm-frond edges slightly crisper on Forward+. |
| `vinuni-arches` (14:30) | **Near-identical** | White neoclassical arches & plaster joints (`ware.gdshader`), curved colonnade, red/white barrier arm, guard booth, blue bench, lawn & foliage shadows. | Slightly sharper shadow edges / no MSAA on Web; overall colour and exposure match closely. |
| `techno-lobby` (14:00) | **Near-identical** | Marble reception desk, wood-slat wall, `"TECHNOPARK TOWER"` lettering, elevators, turnstiles, mezzanine, ceiling LED strips, glass door mullions, BQL guard & staff. | Slightly softer specular sheen on tiled floor without SSR; lighting and characters match cleanly. |
| `vincom-dusk` (18:30) | **Good (1 known bug)** | Gold/silver vertical mall fins, lit multi-story mall interiors (`_panes`/`_clear`), curved entrance canopy, palms, shoppers, food cart, warm dusk asphalt near palms (`EMISSION` fix). | Dark vertical storefront mullions (on `fronts._solid` surface 0) are missing in WebGL 2; right-side foreground road receives fewer street lamps due to Compatibility's 8-light-per-mesh limit. |
| `rain-haiau` (17:36, rain 0.7) | **Good (1 known bug)** | Warm glowing wet-asphalt lamp streaks (`EMISSION = anka_to_screen(EMISSION)` fix), tactile yellow paving, falling rain streaks, palm fronds, `"QUÁN CÀ PHÊ HẢI ÂU 2"` awning, mid/far villas (>62 m `_shell`). | Near-camera (<62 m) villa exterior wall panels (`fronts._solid` surface 0) are missing; street-lamp halos appear slightly larger/brighter under LDR glow. |
| `s1-plaza` (09:30) | **Degraded (1 known bug)** | Road, kerbs, foreground hedges, trees, open garage concrete interior/columns/lights, far towers (`_shell`), stocked ground-floor shop interiors (`_panes`/`_clear`). | Exterior garage colour bands (`g band`), S1 tower concrete facade panels, and shop sign boards (all on `fronts._solid` surface 0) do not rasterize in WebGL 2. |
| `s1-dusk` (18:30) | **Degraded (1 known bug)** | Warm street-lamp-lit asphalt & grass, glowing garage strip lights, warm lit apartment windows and ground-floor shop shelves (`_panes`/`_clear`), far tower night lights. | Same `fronts._solid` surface 0 omission on near garage exterior bands, tower facade walls, and shop signs. |
| `s1-night` (20:30) | **Degraded (1 known bug)** | Warm night lamp pools on street, garage interior lighting, lit apartment windows and ground-floor shops, distant illuminated towers. | Same `fronts._solid` surface 0 omission on near garage bands, tower walls, and shop signs. |
| `s1-street` (11:00) | **Degraded (1 known bug)** | Garage interior columns/hazard stripes/ceiling lights on right, stocked supermarket & bookstore interiors (`_panes`/`_clear`) and outdoor tables on left, distant tower ahead. | Same `fronts._solid` surface 0 omission on near shopfront walls & signs; shaded road slightly darker without indirect wall bounce from missing facades. |

### Open WebGL 2 Bug Diagnosis: Missing Near `fronts._solid` (Surface 0) — **FIXED (`802afaa`, 2027-01-02)**

- **Root cause (Claude Fable):** `for (int i = 0; i < 2; i++)` in `anka_bills()` (`addons/anka_world/fronts/front.gdshaderinc`) caused the depth-only prepass and shadow programs of `fronts/cell.gdshader` to link without error and draw nothing under Chrome ANGLE over NVIDIA OpenGL ES (`--use-angle=gl-egl`; ANGLE Vulkan on the same GPU drew normally, and desktop Godot `--rendering-method gl_compatibility` on `acer-aspire` actually ran Mesa llvmpipe under Xvfb). Because near walls never wrote depth, everything behind them painted over them.
- **Fix:** `Web.mend_fronts()` / `Web.bills_as_calls()` in `game/web.gd` unrolls the 2-round loop into two `anka_bill()` calls before `game/place/walls.gd:_worded()` compiles wall shaders under `Web.simple()` (desktop Forward+ is untouched). Guarded by `tests/test_web_mend.gd`; upstream engine fix filed as `docs/engine-wishes/09-bills-loop.{md,patch}`.
- **Proof in Chrome (NVIDIA GTX 1650, `--use-angle=gl-egl`, `~/novino-web-walls/matched/beside/`):** `s1-plaza` mean diff vs Forward+ dropped `29.7 → 22.4`, `s1-dusk` `36.6 → 8.7`, `vincom-dusk` `29.9 → 22.9`, `rain-haiau` `25.1 → 13.2` — near walls, bands, frames, sign boards, and villas draw whole with 0 errors.
- **Lamp limit & remaining light differences:** `limits/opengl/max_lights_per_object.web=16` in `game/project.godot` removed the dark road patch before VeryCommercial (`vincom-dusk` road band `35,33,37 → 175,150,121` vs Forward+ `158,132,101`). Remaining Compatibility lighting differences noted in `~/novino-web-walls/matched/beside/`: daytime shade is ~half as bright under Compatibility (both desktop Mesa and browser), lit `vincom-dusk` road is 10–25% brighter than Forward+, and `rain-haiau` lamp halos/pavement are brighter.

### Live Gameplay Proof (Chrome 159, GeForce GTX 1650, `v-ddf3b8ba60c5`)

Run command: `~/tools/wait-memory.sh xvfb-run -a -s "-screen 0 1280x720x24" node tools/web_bench.mjs --page ~/novino-web/site --out ~/novino-web/matched/web --mode all --vsync-off --rounds 3 --sample-sec 2.0 --soak-sec 60` (`~/novino-web/matched/web/report.json`, 19m 01s continuous session).

- **GPU Adapter:** `ANGLE (NVIDIA Corporation, NVIDIA GeForce GTX 1650/PCIe/SSE2, OpenGL ES 3.2)` (`MAX_TEXTURE_IMAGE_UNITS = 32`, real hardware GPU — no SwiftShader/llvmpipe).
- **Zero Errors & Branding:** `console.errors = 0`, `console.exceptions = 0`, `console.failedReq = 0`, `glErr = 0`, `atumRenderer.strange = 0`. Zero Godot branding (`title: "Novino"`, `mentionsGodot: false`, custom `index.icon.png` / `index.apple-touch-icon.png` / `index.png` all HTTP 200).
- **Console Warnings (280 total, non-fatal):** Predominantly `GL_INVALID_OPERATION: glBlitFramebuffer: Depth/stencil buffer format combination not allowed for blit` from Godot 4.7.2 WebGL 2 default-FBO depth copy on `hint_depth_texture` shaders, plus 1 transient pointer-lock re-acquire warning after Escape and 1 `link preload` hint for `index.wasm`.
- **Every gameplay step verified with real key/mouse events + screenshots (`~/novino-web/matched/web/play_00_loading.png` .. `play_13_continued.png`):**
  - **a) Loading & EN/VI Title + Audio:** Custom `play_00_loading.png`, EN (`play_01_title_en.png`) & VI (`play_02_title_vi.png`, F8 toggle `lang="vi"`, all Vietnamese diacritics crisp, Quit button hidden, `#sound` centered top and synced to `"Nhấn chuột hoặc phím bất kỳ để bật âm thanh."`). AudioContext unlocked on click (`suspended` → `running`).
  - **b) New Game & Prologue Cutscene:** `play_03_prologue.png` (`scenePlaying: true`, `curtainBusy: false`, `frontsNamed: true`, Phong with birthday cupcake & candle, fridge notes, letterbox bars, subtitles; Escape×2 skips cleanly).
  - **c) Street by Day & 18:30:** Real `W` walk + mouse look on foot (`walkDayDeltaM = 0.66 m`, `play_04_street_day.png`) and evening street lighting at 18:30 (`play_05_street_1830.png`).
  - **d) Fight (Brawl Practice `sapphire4`):** Real combat inputs (`W`, LMB, `R` heavy, `Space` dodge; `arenaState = "fight"`, `play_06_fight.png`, 4 rivals, Boxing stance & HUD, counter ring).
  - **e) Scooter & Car through Traffic:** Real `W` drive on VinFast Evo200 (`play_07_scooter.png`, `10 km/h`, `scooterDeltaM = 4.65 m`) and VinFast VF 7 (`play_08_car.png`, `31 km/h`, `carDeltaM = 10.99 m`) down Hải Âu past sidewalk cafés & traffic.
  - **f) Lake Shore, Rain, Shop Street, TechnoPark Lobby:** `play_09_lake.png` (Crystal Salt Lagoon shore + attendant prompt), `play_10_rain.png` (17:36 rain 0.7 with glowing wet asphalt, rain streaks & traffic), `play_11_shop.png` (Sapphire S1.02 lit shops & garage), `play_12_lobby.png` (TechnoPark Lobby; streams in asynchronously over ~2 s, fully populated in `play_13_continued.png` and `views/techno-lobby.png`).
  - **g) Save, Reload, Continue:** Saved at TechnoPark Lobby `[-610, 0.1, 621]` at `14.01 h`, reloaded the page cleanly, selected **Continue** via real keyboard events (`ArrowDown` + `Enter`) — restored exact saved position `[-610, 0.1, 621]`, exact hour `14.01`, closed menu (`menuClosed: true`, `started: true`, `play_13_continued.png`).

### Boot Time, Transfer, Memory & Runtime Shaders (GTX 1650)

| Metric | Measured Value | Host Load / Swap / Notes |
| --- | --- | --- |
| **First-visit transfer (Brotli)** | **356.17 MB** transferred (`526.04 MB` decoded via browser requests; full published pack `373 MB` Br / `552 MB` unpacked) | `hostStart`: load `4.32 / 6.36`, `2,825 MiB` avail, `1,395 MiB` swap |
| **Cold boot to title** | **70.93 s** | Godot ticks: `roads` 7.2 s, `town` 7.8 s, `finish` 18.6 s, `ground` 19.7 s, `landmarks` 20.2 s, `furniture` 21.8 s, `life` 30.2 s, `driving` 31.7 s, `early` 32.4 s, `ready` 54.2 s (+16.7 s download/Wasm/shader startup) |
| **Warm reload to title** | **53.13 s** | Cache Storage hits pieces, but still mounts 552 MB pack into MEMFS + runs `main._ready()` + links 320 boot programs |
| **Memory at Title** | JS heap **571.2 MiB** used (`596.8 MiB` total), **VRAM 1,234.9 MiB** | Single-threaded Wasm + MEMFS holds full monolithic `.pck` |
| **Memory after 19 min play + 60 s soak** | JS heap **558.8 MiB** used (`560.0 MiB` total), **VRAM 1,936.6 MiB** (peak `1,947.8 MiB` in fight) | `hostEnd`: load `6.77 / 10.20`, `1,987 MiB` avail, `7,254 MiB` swap. **Zero JS heap growth/leak**; VRAM grew `+702 MiB` from cast + town streaming |
| **Shaders linked (cold session / post-reload)** | Boot: **383 / 320** links (`57.6 / 11.5 ms`); Play: **427 / 476** links (`13.8 / 139.3 ms`) | Max single `linkProgram` pause during play: **45.9 ms** (8 pauses ≥ 5 ms: `45.9, 15.8, 10.2, 8.7, 8.1, 8.0, 7.8, 6.4 ms`) |

### Per-Scene Frame Cost, Draws, Triangles & Pass Leave-Outs (Vsync Off, 3 Rounds)

> **Machine load note:** `acer-aspire` ran with concurrent Atum World lanes (`load1 = 8.5–15.1`, `swap = 8.5–11.6 GiB`). Wall-clock ms (especially `traffic-ride` under 11 GiB swap) rank relative bottlenecks on this machine only and are **not** player verdicts; use **draws, triangles, VRAM, bytes, and `probe.js` pass ratios** to rank cuts, and run `node tools/web_bench.mjs --page FOLDER --out FOLDER --mode measure --vsync-off` on a quiet MacBook for authoritative wall ms.
>
> **Sampler note:** During this capture, multiple same-timestamp `rAF` callbacks split `p50` wall ms in `sampleScene`; `p50` below is `atumProbe.compare`'s true rendered-frame median (`probe.frame.median`), while `p95`, `worst`, and `CPU p95` come from `sampleScene`. (`tools/web_bench.mjs` has since been updated to merge same-timestamp `rAF` callbacks for future runs.)

| Scene | Host Load1 / Swap | Frame p50 (`probe`) / p95 / Worst (ms) | CPU Thread p95 (ms) | WebGL 2 Draws (`main` + `sun` + `skin`/`shape` + other) | WebGL 2 Triangles (`main` + `sun`) | VRAM (MiB) | `probe.js` Median Savings (ms): `skin` / `sun` / `lamp` / `main` | Extra Pass Leave-Outs (Godot Draws / Tris Saved) |
| --- | --- | ---: | ---: | --- | --- | ---: | --- | --- |
| **street-day** (S1 plaza, 09:30) | `12.87` / `8.5 GiB` | **25.05** / 46.6 / 55.8 | 38.3 | **1,953** (`1,704` + `239` + `0`/`0` + `10`) | **4.49 M** + **0.45 M** | 1,583 | `+0.31` / `-0.11` / `-5.87` / **+6.52** | `leaves`: **-231 draws / -363 K tris** (-65 K shadow); `reflections`: 0; `glass`: 0 |
| **street-night** (S1 plaza, 20:30) | `15.12` / `11.6 GiB` | **20.87** / 57.5 / 984.0 | 45.5 | **1,864** (`1,854` + `0` + `0`/`0` + `10`) | **4.51 M** + **0** | 1,583 | `-1.66` / `+1.14` / `-1.78` / **+2.16** | `leaves`: **-185 draws / -363 K tris**; `reflections`: 0; `glass`: 0 |
| **lake-shore** (Lagoon, 09:30) | `12.40` / `9.8 GiB` | **30.21** / 235.9 / 367.4 | 122.7 | **1,105** (`945` + `150` + `0`/`0` + `10`) | **4.40 M** + **0.90 M** | 1,577 | `-4.97` / **+8.22** / `+3.48` / **+3.31** | `leaves`: **-138 draws / -353 K tris** (-133 K shadow); `water`: -4 draws / -2.7 K tris |
| **traffic-ride** (Hải Âu scooter, 15:00) | `14.63` / `11.0 GiB` | **240.20*** / 776.8 / 14,500 | 759.3* | **1,562** (`1,142` + `307` + `6`/`10` + `97`) | **4.18 M** + **0.50 M** | 1,573 | **+83.72*** / `-166.3*` / `+33.6*` / `+12.1*` | `leaves`: **-154 draws / -304 K tris** (-77 K sh); `glass`: **-47 / -43 K**; `refl`: **-43 / -42 K** |
| **fight** (Sapphire 4 practice) | `11.75` / `9.4 GiB` | **32.55** / 37.8 / 94.1 | 28.8 | **2,134** (`1,524` + `411` + `16`/`70` + `113`) | **5.23 M** + **0.67 M** | 1,948 | **+5.90** / `-1.91` / `-7.09` / **+4.73** | *(Arena `SubViewport` renders over full active town — see Rank 6!)* |
| **cutscene** (`open_eighteen`) | `8.55` / `8.8 GiB` | **43.03** / 53.9 / 89.6 | 49.3 | **1,157** (`846` + `267` + `10`/`16` + `18`) | **2.34 M** + **0.54 M** | 1,944 | `+0.62` / `-10.4` / `+1.69` / `+0.15` | *(10 skin + 16 blend-shape TF draws + 544 K shadow tris)* |

*\*`traffic-ride` overlapped a heavy swap spike (`11.0 GiB` swap, `load1 = 14.63`), inflating its wall-clock ms and probe variance; rely on its exact draw/triangle/pass counts (`1,562` draws, `4.18 M + 0.50 M` tris, `307` sun draws, `25` glow, `70` UI) and re-time on a quiet MacBook.*

**Top measured bottlenecks revealed by the numbers:**
1. **First-visit bytes & VRAM ceiling:** `356–373 MB` Brotli first visit (`552 MB` unpacked) + `1.23 → 1.95 GiB` VRAM (peak during fight/cutscene) + `70.9 s` cold / `53.1 s` warm boot.
2. **Main-pass draw & triangle volume:** Streets push **1,704–1,854 WebGL 2 main draws and 4.49–4.51 M triangles** per frame (`1,953` total draws/frame), keeping `main` the #1 steady frame cost on streets (`+6.52 ms` saved when omitted).
3. **Sun shadow triangles on open shores & traffic:** `lake-shore` pushes **900,508 sun-shadow triangles** (`150` draws), costing **8.22 ms median** (`+4.93` to `+20.22 ms`) — over 27% of the entire lake-shore frame!
4. **Fight `skin` + `shape` (70 blend-shape TF draws) + background town still rendering behind Brawl Practice:** `fight` pushes **2,134 draws / 5.23 M main tris / 670 K shadow tris** because the full Ocean Park world stays active under `_practice` (`SubViewport`), and `skin`/`shape` (`16` skin + `70` blend-shape draws) alone costs **5.90 ms median** (~18% of fight frame time, mirroring Veil's #1 fight finding).
5. **Foliage (`leaves`):** Leaving out `grove` + `lawn` + `tufts` immediately cuts **138–231 Godot draw calls**, **304–363 K visible triangles**, and **65–133 K shadow triangles** across every outdoor scene.
6. **Runtime shader links:** `427–476` `linkProgram` calls happen during play (up to **45.9 ms** single pause; 8 pauses ≥ 5 ms), because `programs.json` is currently empty and `parallelShaders`/`glCache` are not pre-populated.

---

### The same page after the merge with release nine (Atum World `0191d3ab`, 2027-01-02)

Built once with `sh tools/web.sh` and played in Chrome on the GTX 1650. All numbers were taken while other lanes used the machine.

- **Errors:** no console error, exception, failed request or WebGL error in three runs of Chrome. `strange` is 0.
- **Pictures:** the ten views look as in the first build, with the walls of near houses missing as before. Halos in rain are smaller and nearer to the desktop's. The sky at 18:30 has the red of release nine. What one sees of the towers of S1 behind the missing walls is darker. In `techno-lobby` the people had not come in yet when the picture was taken.
- **Counts in the ten views:** 32 to 223 draws fewer, 9 to 25 % fewer triangles in the picture, and 98 to 152 MiB less video memory. Triangles in the sun's shadow went up by 5 to 11 % in three views and down by 3 to 9 % in three.
- **Start:** 73 s cold and 58 s after a reload on a free machine, as before (71 and 53 s). The very first start of a new build took 174 s: the scripts were not slower, but the graphics driver met every shader for the first time and had 109 s to do until the first picture. A player who comes for the first time is in that case too, so a start should also be measured with new shaders.
- **Dusk straight after a view by day is lit white for some seconds.** The simple renderer takes the light of the sky over step by step. `s1-dusk` of the first build has the same fault. After 8 s the picture is right. `web_bench.mjs` waits 1.8 s between views, which is too short when the machine is busy.
- **Saving:** in the first run of the proof "Continue" was grey after the reload, two seconds after the save and with 587 MiB of memory left. In a second run the save stood in the browser's store and "Continue" brought back place and hour. The likely reason is that the browser had not finished storing it. This was not proved.

### Part C: sun shadows, foliage, lawns and water in the browser (2027-01-02)

All browser outdoor cuts are gated behind `Web.outdoor_budget()` in `game/web.gd` (empty on Forward+ desktop, so desktop rendering is untouched) and applied by `game/place/web_trim.gd` from `game/place/rig.gd`, `game/place/turf.gd`, and `game/place/ground.gd`. Engine settings needed to replace the runtime workarounds cleanly are filed as [wish 07](engine-wishes/07-outdoor-web-budget.md) (`07-outdoor-web-budget.patch`).

1. **Sun shadows (`shadows`):** In `rig.gd`, `sun.directional_shadow_max_distance` drops `260 -> 95 m` with `directional_shadow_split_1 = 0.34` (~32 m split 0) and `directional_shadow_atlas_set_size(2048, true)` (4× fewer shadow-atlas pixels). In `ground.gd` → `WebTrim.furniture_shadows()`, all `SHADOWS_ONLY` thatched-hut and slatted-lounger blocks (matched by shared `multimesh.mesh`, catching auto-named `@MultiMeshInstance3D@*` blocks) are replaced with a 14-sided cone+post proxy (~84 tris vs ~900+, 48 m cells, `reach 55 m`) and a 2-box lounger proxy (24 tris vs ~450+, 36 m cells, `reach 35 m`). Forward+ `--middle --list` showed those hut and lounger shadow blocks alone accounted for **598,078 shadow tris (64.5 %)** at `lagoon-beach` and **838,612 (76.2 %)** at `title-pier`.
2. **Foliage (`grove`):** Collapses `_cells` plant variants to 1 per species (`v = 0`), merges multi-variant `_far` hedge body batches per 320 m block, tightens `near 20 -> 14 m`, `mid 75 -> 52 m`, `shade 55 -> 36 m` (updating material `span` uniforms), and disables `layers` on `_far` billboard `SHADOWS_ONLY` blocks and low ground-cover shadows (`height < 0.65 m`).
3. **Lawn & tufts (`lawn`):** Rebuilds `finish.lawn` from 16 tiles (`radius 9.0, spacing 0.08`) to 4 tiles (`radius 6.5, spacing 0.115`) and resets `tufts` to 2 rings (`parts: 2`, dropping Ring 2 `25–60 m`; 8 tiles total vs 108), re-binding `finish.still`.
4. **Water (`water`):** Patches `lakes._water_shader` via `Web.patch_shader()` from 13 to 7 ripple octaves (`pow(0.58, f)`, `steep * 0.54` preserving RMS slope) and from 5 to 3 open-air reflection rays (`w_i == 1` center sky ray).

#### In-turns browser ladder (Chrome WebGL 2, NVIDIA GTX 1650, vsync off, 2 alternating rounds)

Measured on a quiet machine (`load1 = 1.5–1.8`, `swap = 2.1 GiB`, `~/novino-web-c/ladder1/report.json`) with `window.novino.cut()` toggling each cut live in turns (`0` console errors, `0` exceptions, `0` failed requests, `glErr = 0`, `strange = 0`):

| View & Step | Frame p50 (ms) | Godot Draws | WebGL 2 Draws (`main` + `sun`) | Visible Tris | Godot Shadow Tris | Notes |
| --- | ---: | ---: | --- | ---: | ---: | --- |
| `lagoon-beach` `0_base` | 10.0* | 579 | 1,010 (`858` + `142`) | 2,040,816 | 1,040,904 | *r1 steady (r0 was 27.6 ms during 4096 atlas resize) |
| `lagoon-beach` `1_shadows` | 9.7 / 10.1 | 569 (-10) | 1,000 (`858` + `132`) | 2,040,816 | 490,056 (**-550,848**) | Hut/lounger proxies + 95 m / 2048 atlas |
| `lagoon-beach` `2_grove` | 9.2 / 9.5 | 510 (-59) | 906 (`788` + `108`) | 2,020,870 | 394,884 (**-95,172**) | 1 variant, tighter radii, no far/low shadows |
| `lagoon-beach` `3_lawn` | 9.2 / 9.2 | 498 (-12) | 882 (`764` + `108`) | 2,003,960 | 394,884 | 4 lawn tiles + 2-ring tufts (-5.5 MiB VRAM) |
| `lagoon-beach` `4_all` (`+water`) | 9.2 / 9.1 | **498 (-81)** | **882 (-128)** (`-94` / `-34`) | **2,003,960 (-36,856)** | **394,884 (-646,020, -62.1%)** | `atumProbe` `sun` tris: `883,038 -> 237,018` (**-73.2%**) |
| `s1-plaza` `0_base` | 12.9 / 12.9 | 1,035 | 1,838 (`1,609` + `219`) | 2,110,455 | 586,725 | Street baseline |
| `s1-plaza` `1_shadows` | 12.9 / 12.9 | 981 (-54) | 1,784 (`1,609` + `165`) | 2,110,455 | 480,290 (-106,435) | Sun distance 95 m |
| `s1-plaza` `2_grove` | 11.8 / 11.9 | 893 (-88) | 1,634 (`1,485` + `139`) | 2,063,747 | 434,830 (-45,460) | Largest street draw & CPU cut (-1.05 ms) |
| `s1-plaza` `3_lawn` | 11.7 / 11.9 | 860 (-33) | 1,568 (`1,419` + `139`) | 2,030,247 | 434,830 | Coarser lawn/tufts (-5.5 MiB VRAM) |
| `s1-plaza` `4_all` (`+water`) | **11.8 (-1.1)** | **860 (-175)** | **1,568 (-270)** (`-190` / `-80`) | **2,030,247 (-80,208)** | **434,830 (-151,895, -25.9%)** | No water in view |
| `title-pier` (`0_base -> 4_all`) | **11.3 -> 10.3** | **899 -> 784 (-115)** | **1,604 -> 1,458 (-146)** | 2,454,784 -> 2,432,236 | **1,248,532 -> 344,124 (-72.4%)** | -904,408 shadow tris, `sun` draws `197 -> 113` |
| `vinuni-arches` (`0_base -> 4_all`) | **10.4 -> 9.9** | **915 -> 773 (-142)** | **1,689 -> 1,467 (-222)** | 1,919,586 -> 1,857,144 | **378,502 -> 310,013 (-18.1%)** | `main -160`, `sun -62` |

`atumProbe.compare(['sun', 'main'])` at `lagoon-beach` dropped frame median `9.88 -> 9.17 ms` (`-0.71 ms`), `sun` pass `0.79 -> 0.47 ms` (`142 -> 108` draws, `883,038 -> 237,018` tris, **-73.2 %**), and `main` pass `3.56 -> 3.13 ms` (`858 -> 764` draws, `3,348,735 -> 3,275,023` tris). Note that on a quiet GTX 1650 the entire `lagoon-beach` frame takes only 9.9 ms (`sun` = 0.79 ms), whereas the earlier 8.22 ms figure was taken under `load1 = 12.4 / swap 9.8 GiB`; cutting 73.2 % of sun-shadow triangles and 75 % of shadow-atlas pixels removes the dominant shore shadow bottleneck on weaker/integrated browser GPUs too.

#### Matched 10-view check (`~/Code/novino-web9` vs `~/novino-web-c/bench1`)

All 10 views in `tests/web_views.json` were captured and inspected side-by-side against `~/Code/novino-web9/matched-views/views/`:
- **`title-pier` (`-115` draws, `-72.4 %` shTris, mean diff `0.79/255`), `s1-plaza` (`-191` draws, `3.38/255`), `vinuni-arches` (`-142` draws, `3.09/255`), `techno-lobby` (`-139` draws, `0.41/255`), `vincom-dusk` (`-35` draws, `1.40/255`), `s1-dusk` / `s1-night` (`-101` draws each, `5.22 / 3.15`):** visually indistinguishable at a normal look; crisp tree/hut/lounger shadows, full lawn coverage, intact water reflections and ripples.
- **`lagoon-beach` (`-83` draws, `-62.1 %` shTris, `20.67/255`) and `rain-haiau` (`-80` draws, `7.99/255`):** pixel diff comes from cloud drift / raindrops and foreground coconut palms switching from variant 1 to variant 0 (1-variant grove collapse); framing, foliage fullness, hut/lounger shadows, grass and water look clean.
- **`s1-street` (`-182` draws, `-40.5 %` shTris, `20.75/255`):** darker ambient came only from `s1-street` (11:00) running 1.8 s after `s1-night` (20:30) while the Compatibility sky cubemap settled incrementally.

#### Desktop `--middle` `lawn-day` (`tests/evening_views.json`) diagnosis & proposals

Inspected on Forward+ (`--middle`, 1280×720, GTX 1650; baseline: **909 seen draws / 2,286,766 tris**, **380 shadow draws / 556,718 shadow tris**):
- **`--off` breakdown:** `finish/finish` accounts for **-489 seen draws / -886,544 tris** and **-165 shadow draws / -306,158 shadow tris** (`walls` `-321` seen / `-459 K` tris / `-94` shadow; `grove` `-111` seen / `-242 K` tris / `-55` shadow / `-136.5 K` shadow tris; remaining fences/bars/wires/lamps `-57` seen / `-185 K` tris / `-16` shadow / `-116 K` shadow tris). `furniture` accounts for **-223 seen / -87 shadow**, of which `furniture/courts` alone is **-150 seen + -48 shadow = -198 draws** for only **11,887 seen + 7,996 shadow tris** (41 courts creating 4–6 individual `MeshInstance3D`s each out to 420–900 m). `life/fleet/distant` adds **-52 seen / -612,571 tris** and **-99 shadow / -93,996 tris**. `finish/tufts` (`-43` seen / `-67,086` tris) and `finish/lawn` (`-7` seen / `-38,924` tris) place **106,010 alpha-scissor grass triangles** across the lower ~40 % of the screen, which becomes a heavy Retina fragment-overdraw hot spot at 2560×1440 on a MacBook.
- **Two proposed `--middle` cuts** (not applied to desktop Forward+; matched pictures verified before/after):
  1. **Tighter `--middle` sun shadows + distant court props (`rig.gd`, `grove`, `furniture/courts`):** shorten `directional_shadow_max_distance` `260 -> 130 m` with `split_1 = 0.292` (keeping Split 0 identical at 38 m), turn off `grove._far` billboard shadows, and cap court shadows at 70 m / non-surface court props at 160 m. Saves **-51 seen draws, -88 shadow draws (`-23.2 %`), -116,249 shadow tris (`-20.9 %`)** (`-139` total draws); visually identical (`mean = 0.83/255`, solely async shop signs finishing). Batching `courts.gd`'s per-court sub-meshes can recover up to another ~99 seen + ~41 shadow draws.
  2. **Coarser `--middle` tuft rings (`turf.gd` / `tufts.gd`):** drop Ring 2 (`25–60 m`) and cut Ring 0/1 tile subdivisions (`parts: 4 -> 2`, `6 -> 3`), optionally paired with slightly wider foreground blade spacing (`lawn 0.08 -> 0.10`, tuft Ring 0 `0.22 -> 0.28` with width compensation) to cut Retina alpha-scissor fill cost. The 2-ring tile cut alone saves **-35 seen draws** (`tufts 43 -> 8`, `mean = 2.00/255`, barely noticeable at a normal look). Together both proposals cut **-86 seen + -88 shadow = -174 draws** and **-116,249 shadow tris** on `lawn-day` for MacBook timing.

### Part F: traffic, distant vehicles, player shadows and car reflections in the browser (2027-01-02)

All browser traffic, vehicle-shadow, and reflection cuts live in `game/place/web_traffic.gd` and are strictly gated behind `Web.simple()` (minimal hooks in `game/place/life.gd` and `game/place/finish.gd`; player vehicle adjustments go through `main.parts.driving` without editing `driving.gd`), leaving desktop Forward+ rendering completely untouched. Upstream engine options to replace the runtime workarounds cleanly are filed as [wish 12](engine-wishes/12-web-traffic-and-reflections.md) (`12-web-traffic-and-reflections.patch`).

1. **Distant & parked vehicle shadows (`shadows`):** Tightens `fleet.far_shade 400 -> 65 m` (ambient `_foot` contact shadows still ground cars to 80 m), `fleet.shade 90 -> 55 m`, and `fleet.plain_shade 45 -> 0 m` so distant/parked vehicle batches use the ~140-tri `hull` shadow instead of 1,500–2,640-tri `sealed(far)` batches (`-36` to `-44` WebGL sun draws and `-53 K` to `-167 K` shadow tris across streets and lagoon).
2. **Whole-vehicle & mid-LOD budget (`lod`):** Tightens `fleet.most 2 -> 1`, `fleet.near 18 -> 13 m`, `fleet.mid_reach 40 -> 20 m`, `fleet.far_reach 900 -> 220 m`, and `fleet.sign_reach 60 -> 32 m`. Moving a near AI car from a 45–77-mesh `body.glb.bin` (~126K–342K tris) to `mid.glb.bin` (1 instanced draw) saves up to `-66` Godot draws / `-126` WebGL main draws (`rain-haiau`, pixel mean diff `0.10/255`).
3. **Player-vehicle shadow proxy (`ride_shadow`):** `fleet.light_shadows = true` only covers AI traffic; the player's own vehicle (`ride.car`) otherwise casts full `body.glb.bin` + `cabin.glb.bin` shadows (`vinfast_vf7`: 341,938 tris / 66 meshes × 2 cascades; `vinfast_evo200`: 86,630 tris / 51 meshes × 2 cascades). `WebTraffic._sync_ride()` disables `ride.car.shadows(false)` and attaches a single-draw `SHADOWS_ONLY` child reusing `fleet.distant.models[ride.folder].shade` (`sealed(far)`, ~2,500 tris cars / ~1,500 tris bikes), cutting **~991,000 shadow tris and ~219 WebGL sun draws per frame** while driving the VF 7.
4. **Local traffic concentration & shopfront scooters (`traffic`):** Tightens `around.far 380 -> 240 m` with `around.count * 0.72` (increasing local moving-traffic density per km² by ~1.8× while reducing unseen far vehicles by 28 %) and trims shopfront scooter rows `STANDS 75 -> 50 m`.
5. **Car-paint reflection probe & cabin mirrors (`mirror`):** Replaces `finish.gd:_paint_at_speed()` (which fired 2–7 full 6-face cubemap captures per 5 s during rides, submitting 1,570–1,750 extra draws and 6.0–7.3 M tris in a single frame for 133–307+ ms spikes) with sparse updates on teleports (`>=24 m`) or `>=85 m` + `>=300` frames, widens probe `size` to `(160, 20, 160)`, cuts `max_distance 110 -> 55 m`, raises `mesh_lod_threshold 6 -> 12`, and strips `Surroundings.PAINT` individual vehicles from the 6 cubemap faces. Also throttles cabin rear-view mirror `SubViewport`s (`every 1 -> 4`, width `320 -> 192 px`, `far 650 -> 160 m`, dropping `Surroundings.SMALL`).
   - **Dropped:** Hard-disabling `ReflectionProbe` (`mirror_off`) was tested in the ladder and rejected — sparse `mirror` already cuts mid-ride 6-face spikes to **0** (`maxGlow 1,698 -> 32`) while keeping street & palm reflections on car paint and glass.

#### Alternating in-turns results (`old, new, new, old`, Chrome WebGL 2, GTX 1650, `v-455bbe2b36fa`)

Measured with `~/novino-web-f/measure_f.mjs --mode ab --shots` (`~/novino-web-f/new/ab/report.json`, all 4 vehicle volumes loaded, `0` console errors, `0` exceptions, `0` warnings, `glErr = 0`, `strange = 0`):

| Scene / Ride (mean of `old` vs `new` turns) | Frame p50 (ms) | Frame p99 / Max (ms) | Probe Spikes (`>45` glow draws) | Godot Draws | WebGL 2 Draws (`main` + `sun`) | Godot Shadow Tris | VRAM (MiB) | Matched Shot Diff |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `s1-plaza` (09:30) | `12.55 -> 11.45` (**-8.8 %**) | `72.9 -> 73.2` | `0 -> 0` | `968 -> 919` (**-49**) | `1,493+212 -> 1,479+170` (**-56**) | `523,170 -> 424,616` (**-18.8 %**) | `1,413.8 -> 1,413.8` | `0.12 / 255` |
| `s1-street` (11:00) | `12.05 -> 11.55` (**-4.1 %**) | `47.3 -> 54.4` | `0 -> 0` | `780 -> 729` (**-51**) | `1,130+196 -> 1,116+152` (**-58**) | `427,030 -> 305,919` (**-28.4 %**) | `1,414.2 -> 1,414.2` | `0.35 / 255` |
| `vincom-dusk` (18:30) | `9.65 -> 9.25` (**-4.1 %**) | `27.3 -> 20.8` | `0 -> 0` | `463 -> 458` (-5) | `839+0 -> 829+0` (-10) | `0 -> 0` | `1,407.6 -> 1,407.6` | `0.09 / 255` |
| `rain-haiau` (17:36, rain 0.7) | `12.15 -> 11.30` (**-7.0 %**) | `30.4 -> 28.9` | `0 -> 0` | `580 -> 514` (**-66**) | `1,069+0 -> 943+0` (**-126**) | `0 -> 0` | `1,413.1 -> 1,412.6` | `0.10 / 255` |
| `lagoon-beach` (09:30) | `10.70 -> 10.35` (-3.3 %) | `28.2 -> 27.6` | `0 -> 0` | `589 -> 538` (**-51**) | `840+164 -> 822+122` (**-60**) | `378,456 -> 312,096` (**-17.5 %**) | `1,412.9 -> 1,412.9` | `0.00 / 255` |
| `ride-scooter-haiau` (Evo200, 5 s) | `107.35 -> 61.60` (**-42.6 %**) | `401.2 / 866.1 -> 176.4 / 211.7` | **`2.0 -> 0`** (`maxGlow 1,642 -> 20`) | `954 -> 796` (**-158**) | `1,025+418 -> 1,014+310` (**-119**) | `861,259 -> 595,205` (**-30.9 %**) | `1,686.4 -> 1,693.2` | visually verified |
| `ride-car-haiau` (VF 7, 5 s) | `71.15 -> 43.70` (**-38.6 %**) | **`195.5 / 306.8 -> 79.2 / 99.1`** | **`6.5 -> 0`** (`maxGlow 1,698 -> 32`) | `1,094 -> 791.5` (**-302.5**) | `1,150+527 -> 1,102+286` (**-289**) | **`1,625,804 -> 536,738` (-67.0 %)** | `1,740.1 -> 1,738.9` | visually verified |
| `ride-scooter-s1` (Evo200 S1, 5 s) | `126.40 -> 69.95` (**-44.7 %**) | `235.5 -> 202.2` | **`2.0 -> 0`** (`maxGlow 1,574 -> 19`) | `992 -> 862.5` (**-129.5**) | `1,362+265 -> 1,200+186` (**-242**) | `687,702 -> 482,900` (**-29.8 %**) | `1,716.2 -> 1,718.5` | visually verified |

All matched before/after views (`s1-plaza`, `s1-street`, `vincom-dusk`, `rain-haiau`, `lagoon-beach`) and riding captures (`ride-scooter-haiau`, `ride-car-haiau`, `ride-scooter-s1`) were inspected side-by-side: static street/plaza/rain/mall/lagoon views are visually indistinguishable (`0.00–0.35 / 255` mean diff), traffic remains lively (54 concentrated moving vehicles within 240 m + full kerbside parking and near shopfront scooters), VF 7 and Evo200 shadows stay crisp on the asphalt, and car paint & wet-road reflections stay clean.

### Part B: walls, buildings, shopfronts, sign atlas and sports courts in the browser (2027-01-02)

All browser wall/building/shopfront/court cuts are gated behind `Web.walls_budget()` in `game/web.gd` (empty on Forward+ desktop, leaving desktop rendering and counts untouched) and implemented in `game/place/web_walls.gd` plus browser-only hooks in `game/place/walls.gd` and 4 `Web.simple()`-gated lines in `game/place/finish.gd` (preserving Fable's `_worded()` `anka_bills` mend). Upstream engine settings to replace the workarounds cleanly are filed as [wish 13](engine-wishes/13-fronts-web-budget.md) (`13-fronts-web-budget.patch`).

1. **Far-tile batching (`_batch_far_bodies`, `_batch_far_decks`, `_batch_far_strips`):** merges `fronts` per-tile rooftop bodies (`417 -> ~55` at `1280 m`, `cast_shadow = OFF`), flat roofs `_deck` (`79 -> ~6` at `1400 m`, `cast_shadow = OFF`), and far wall strips `_shell`/`_blind` (`640 m`), relying on `fronts._shadow_box` for distant building shadows.
2. **Fronts `shade = 0.0` and `near = 48.0`:** drops redundant per-cell sun-shadow MultiMeshes (`_shade_nodes`) on WebGL 2 while keeping `fronts._shadow_box` building shadows and `anka_carved` analytical relief shadows intact (`mean = 0.36–1.12/255` on S1 streets), and trims `fronts.near` `62 -> 48 m` (reducing synchronous main-thread `cells()` build area by ~40 % while driving).
3. **Sports-court batching (`_batch_courts`):** merges 968 per-court `MeshInstance3D` nodes across 163 Ocean Park courts into spatial batches (`240 m` surfaces out to `520 m`, `160 m` props/fences/nets, tight `80 m` / `60 m` `SHADOWS_ONLY` pass).
4. **Shopfronts, dusk shop-spill glows, `finish`/`grounds` shadow caps & distant `bars` cull:** trims `finish.near` (`reach 56.25 -> 44 m`, `shade 40 -> 24 m`, `wires 260 -> 140 m`), re-buckets 1,368 tiny `49.5 m` dusk `finish._glows` quads into ~80 `180 m` nodes, caps `finish` Spread and `finish.grounds` shadows at `60 m`, and culls 3D `finish.bars[0]` MultiMeshes beyond `75 m` where `bars.gdshader` already collapses them into `bars_far`.
5. **Fast GPU-merged shop-sign atlas (`FastBoards`) & driving culling hysteresis (`web_hysteresis`):** renders 90 shop signs at `640×80` (`7200 px <= 8192`) across 3 GPU-merged `SubViewport` strips (`3` `glReadPixels` behind `#wait` instead of `90` during early walking, eliminating the 11.8 M-pixel GDScript `_shining()` loop and freeing font glyphs immediately); widens near-wall re-cull hysteresis (`WEB_STEP = 4.5 m`, `WEB_TURN = 0.985`, `WEB_SPARE = 0.30`) and skips unchanged MultiMesh buffer uploads via per-wall `_wid` signatures.

#### Alternating in-turns build comparison (`old1, new1, new2, old2`: `ef64695` vs `d9847b8`)

Measured in Chrome 159 WebGL 2 on NVIDIA GeForce GTX 1650 (`--use-angle=gl-egl`, 1280×720, vsync off, 2.0 s per view + 8 s driving pass, `~/novino-web-b/compare-final/summary.json`). Every turn reported `glErr = 0`, `strange = 0`, `errors = 0`, `exceptions = 0`, `failedReq = 0`. Note: host load varied across turns (`load1 = 7.0–13.6` on `old1`/`new1`, `4.8–7.7` on `new2`, `2.3–4.8` on `old2`), so draws, shadow tris, VRAM, `readPixels`, and buffer bytes are the invariant signals while wall ms show relative trend on `acer-aspire`.

| View | Godot Draws | WebGL 2 Draws (`main` + `sun`) | Godot Shadow Tris (`WebGL sun tris`) | Frame p50 (ms) | Frame p99 (ms) | VRAM (MiB) | Matched Pixel Diff (`old1` vs `new1`) |
| --- | --- | --- | --- | ---: | ---: | ---: | ---: |
| `s1-plaza` | `860 -> 467` (**-393, -45.7%**) | `1,571 -> 871` (**-700, -44.6%**; `1,421->808` + `140->53`) | `435.6K -> 293.9K` (**-141.7K, -32.5%**; GL `277K->136K`, **-50.9%**) | `15.35 -> 11.45` | `208.2 -> 72.4` | `1,154.0 -> 1,103.4` (`-50.6`) | `1.12 / 255` |
| `s1-dusk` | `870 -> 562` (**-308, -35.4%**) | `1,581 -> 966` (**-615, -38.9%**; `1,571->956` + `0`) | `0 -> 0` | `13.10 -> 11.60` | `136.0 -> 191.5` | `1,154.0 -> 1,103.4` (`-50.6`) | `0.99 / 255` |
| `s1-street` | `625 -> 397` (**-228, -36.5%**) | `1,102 -> 736` (**-366, -33.2%**; `967->679` + `125->46`) | `345.6K -> 249.5K` (**-96.1K, -27.8%**; GL `186K->91K`, **-51.1%**) | `10.60 -> 12.65` | `89.3 -> 157.4` | `1,154.0 -> 1,103.4` (`-50.6`) | `0.36 / 255` |
| `vincom-dusk` | `420 -> 306` (**-114, -27.1%**) | `763 -> 538` (**-225, -29.5%**; `753->528` + `0`) | `0 -> 0` | `11.95 -> 9.65` | `112.5 -> 72.3` | `1,147.7 -> 1,098.2` (`-49.5`) | `2.55 / 255` |
| `rain-haiau` | `479 -> 406` (**-73, -15.2%**) | `883 -> 739` (**-144, -16.3%**; `873->729` + `0`) | `0 -> 0` | `11.00 -> 11.45` | `89.3 -> 115.3` | `1,152.8 -> 1,102.8` (`-50.0`) | `0.17 / 255` |
| `vinuni-arches` | `779 -> 463` (**-316, -40.6%**) | `1,483 -> 864` (**-619, -41.7%**; `1,393->787` + `80->67`) | `337.7K -> 336.5K` (`-1.2K`) | `20.25 -> 11.45` | `136.9 -> 47.5` | `1,152.4 -> 1,104.3` (`-48.1`) | **`0.00 / 255`** |
| `title-pier` | `771 -> 386` (**-385, -49.9%**) | `1,443 -> 739` (**-704, -48.8%**; `1,330->692` + `103->37`) | `285.5K -> 240.5K` (**-45.0K, -15.8%**; GL `127K->82K`, **-35.4%**) | `15.20 -> 10.40` | `47.5 -> 53.5` | `1,151.8 -> 1,102.1` (`-49.7`) | **`0.00 / 255`** |

- **Sign-atlas GPU readbacks & VRAM:** `glReadPixels` count dropped **`112 -> 25` (-77.7 %)**, total readback stall time dropped **`2,204.2 -> 1,065.9 ms` (-51.6 %)**, and max single stall dropped **`213.0 -> 116.7 ms` (-45.2 %)**. Steady VRAM after `signs_done()` dropped **`1,154 -> 1,103 MiB` (-51 MiB)**, and peak VRAM during early walking (before the old `signs_done()` release) dropped **`1,334 -> 1,103 MiB` (-231 MiB)**.
- **Driving (`--drive`, 8 s cruise down S1):** 4-turn alternating mean cut buffer upload bytes **`26.64 -> 16.93 MiB` (-36.5 %)** and peak per-frame buffer calls **`624 -> 505` (-19.1 %)**. Comparing the two matched 20-frame quiet turns (`old2` vs `new2`, even with `old2` on a quieter host), `new2` improved driving `p50` **`175.6 -> 133.3 ms` (-24.1 %)**, `p99` **`1,459.6 -> 1,031.2 ms` (-29.3 %)**, `worst` **`1,579.6 -> 1,173.6 ms` (-25.7 %)**, `bufCalls` **`9,226 -> 8,624`**, and `bufMiB` **`26.66 -> 23.30 MiB`**.
- **Per-cut alternating ladder (`~/novino-web-b/ladder-exp1/report.json`, kept vs dropped):**
  - **Kept:** `far_bodies_nosh` (`-144 / -75 / -148` Godot draws, `-30.7K / -19.9K` shTris across `s1-plaza / s1-street / vinuni-arches`), `far_strips` (`-48 / -24 / -60` draws, `-1.35 ms` at `vinuni-arches`), `far_decks` (`-30 / -19 / -33` draws), `courts` (`-54 / -35 / -13` draws, `-2.90 ms` at `vinuni-arches`), `shade_0` (`-32 / -30` sun draws, `-19.3K / -31.7K` shTris, `-0.50 ms` on `s1-street`), `finish_shadows` (`-9` sun draws, `-53.2K` shTris on `s1-plaza`), `shopfronts` (`-4 / -3` sun draws, `-17.0K / -15.0K` shTris), `near = 48 m` (`-5` draws on `s1-plaza`, `-40%` driving `cells()` area), `shop_glows`, `bars_reach = 75 m`, `FastBoards`, `web_hysteresis`.
  - **Dropped:** `far_bodies_sh` (batched bodies with shadows ON added `+40K..+60K` shTris), `mirrors = 0` (`0` draws/tris/`0.0 ms` saved), `carved = 0` (`0` draws saved, flattened wall relief), `sparing = false` (`+4` draws, `+1.12M` tris, `+1.40 ms` regression on `s1-plaza`), `apart = false` (combined wall+pane shader caused a GLSL compiler RAM spike under ANGLE).
- **Matched 7-view visual check:** All 7 views (`s1-plaza`, `s1-dusk`, `s1-street`, `vincom-dusk`, `rain-haiau`, `vinuni-arches`, `title-pier`) were inspected side-by-side (`old1` vs `new1`). `title-pier` and `vinuni-arches` are pixel-identical (`mean = 0.00/255`), and the other 5 views stay within `0.17–2.55/255` mean diff with every near wall, garage band, sunlit interior, dusk shop-spill glow, shop interior, and `640×80` Vietnamese shop sign crisp and intact.

---

### Combined Release Nine Web Build Verification (OR-18 + OR-20 A–F + OR-22 + OR-23, 2027-01-02)

Assembled from `70dbb00` (Atum World `0191d3ab`, public cast only, desktop Forward+ untouched), refreshed `tools/web_programs.json` across DPR `1,2` × `world,fight,scenes` (**937 programs / 413 early, 1,850 shaders, 1,786 pipelines**, `13.76 MB` unpacked / `184 KiB` Brotli, `0` errors), and verified end-to-end in Chrome 159 WebGL 2 on NVIDIA GeForce GTX 1650 (`~/novino-web-r9/site`, `v-f23d7de87755`).

#### Pre-pass Baseline vs Combined Release Nine Web Build

| Metric | Pre-Pass Baseline (`v-ddf3b8ba60c5`) | Combined Release Nine (`v-f23d7de87755`) | Change |
| --- | ---: | ---: | ---: |
| **First-visit wire transfer (Brotli)** | 356.17 MB (published 373 MB, 45 reqs) | **122.45 MB** (116.79 MiB, 25 reqs) | **-65.6 %** |
| **Warm reload wire transfer** | cached pieces (45 reqs) | **0 bytes** (14 cached reqs) | **0 B** |
| **Cold boot to title** | 70.93 s | **45.83–47.94 s** (`play`: 47.94 s, `views`: 46.17 s, `measure`: 45.83 s) | **-32 to -35 %** |
| **Warm reload to title** | 53.13 s | **44.29–47.92 s** | **-10 to -17 %** |
| **Title JS heap used / total** | 571.2 / 596.8 MiB | **254.1 / 272.2 MiB** (`views`: 233.0 MiB) | **-55.5 %** |
| **Title VRAM / Steady street VRAM / Fight peak VRAM** | 1,234.9 / 1,583 / 1,947.8 MiB | **1,053.3 / 1,058.8 / 1,780.9 MiB** | **-182 / -524 / -167 MiB** |
| **Runtime `linkProgram` during play (max pause)** | 427–476 links (**45.9 ms max**, 8 pauses ≥ 5 ms) | **41 pre-reload / 1 post-reload (0.1 ms max, 0 pauses ≥ 5 ms)** | **-90 to -99.8 %**, **0 stalls** |
| **Console errors / exceptions / failed reqs / `glErr` / `strange`** | 0 / 0 / 0 / 0 / 0 (280 warnings) | **0 / 0 / 0 / 0 / 0** (0–22 warnings in `views`/`play`) | **All 0** |
| **`street-day` WebGL 2 draws / sun tris / p50** | 1,953 (`1,704+239+10`) / 450 K / 25.05 ms | **947** (`854+83+10`) / **163.9 K** / **10.7 ms** (probe 11.8 ms) | **-51.5 % draws, -63.6 % shTris** |
| **`street-night` WebGL 2 draws / p50** | 1,864 (`1,854+0+10`) / 20.87 ms | **1,014** (`1,004+0+10`) / **10.0 ms** (p99 11.2 ms) | **-45.6 % draws** |
| **`lake-shore` WebGL 2 draws / sun tris / p50** | 1,105 (`945+150+10`) / 900.5 K / 30.21 ms | **644** (`578+56+10`) / **161.0 K** / **9.0 ms** (p99 9.9 ms) | **-41.7 % draws, -82.1 % shTris** |
| **`traffic-ride` WebGL 2 draws / sun tris / p50** | 1,562 (`1,142+307+113`) / 500 K / 240.2 ms* | **1,058** (`860+117+81`) / **235.4 K** / **27.8 ms** (probe median) | **-32.3 % draws, -52.9 % shTris** |
| **`fight` (`sapphire4`) WebGL 2 draws / sun tris / p50** | 2,134 (`1,524+411+199`) / 670 K / 32.55 ms | **249** (`103+40+106`) / **89.5 K** / **5.5 ms** (probe 4.6 ms) | **-88.3 % draws, -86.6 % shTris** |
| **`cutscene` (`open_eighteen`) WebGL 2 draws / sun tris / p50** | 1,157 (`846+267+44`) / 544 K / 43.03 ms | **43** (`24+0+19`) / **0** / **2.8 ms** (sample; 17.4 ms probe) | **-96.3 % draws, -100 % shTris** |

#### Per-Volume Audit (All 27 Altered Vehicles, 0 Real-Brand Folders)

`~/novino-web-r9/stage/assets/{cars,bikes}` verified zero real-brand folders (`vinfast_*`, `toyota_vios`, `hyundai_grand_i10`, `kia_morning`, `mazda_cx5`, `model_y`, `honda_wave_alpha`, `honda_vision`) and all 27 altered vehicles accounted for (19 altered cars + `stand_bus`, with `sparkla_why` stripped by `tools/web_volumes.json`; 7 altered bikes + `stand_scooter`). Every volume populated cleanly:

| Volume | Pieces | Unpacked Size | Wire Size (Brotli) |
| --- | ---: | ---: | ---: |
| `index` | 11 | 161.92 MiB (169.79 MB) | 108.06 MiB (113.31 MB) |
| `lobby` | 1 | 5.21 MiB (5.47 MB) | 4.73 MiB (4.96 MB) |
| `guests` | 1 | 6.75 MiB (7.08 MB) | 3.55 MiB (3.72 MB) |
| `town_south` | 1 | 3.18 MiB (3.33 MB) | 3.08 MiB (3.23 MB) |
| `town_north` | 1 | 4.20 MiB (4.41 MB) | 4.05 MiB (4.24 MB) |
| `bikes` | 2 | 19.74 MiB (20.70 MB) | 8.86 MiB (9.29 MB) |
| `cars_story` | 3 | 33.96 MiB (35.61 MB) | 16.50 MiB (17.31 MB) |
| `cars_veryfast` | 3 | 45.52 MiB (47.73 MB) | 23.42 MiB (24.56 MB) |
| `cars_other` | 2 | 18.68 MiB (19.59 MB) | 9.87 MiB (10.35 MB) |
| `cast_act1` | 2 | 16.12 MiB (16.90 MB) | 14.46 MiB (15.17 MB) |
| `cast_act2` | 1 | 4.42 MiB (4.63 MB) | 3.97 MiB (4.16 MB) |
| `cast_act3` | 1 | 4.07 MiB (4.26 MB) | 3.80 MiB (3.98 MB) |
| `cast_street` | 2 | 16.60 MiB (17.41 MB) | 14.88 MiB (15.60 MB) |
| **All 13 packs** | **31** | **340.37 MiB (356.91 MB)** | **219.23 MiB (229.88 MB)** |
| **First-visit total (`index` + wasm + scripts + icons + `programs.json`)** | — | **214.46 MiB (224.87 MB)** | **116.79 MiB (122.47 MB)** |

#### Visual, Save-Reload & Integration Fixes Verified
- **Visual inspection (`~/novino-web-r9/bench-views/views/`, `~/novino-web-r9/bench-play-final/`):** Near building walls, garage colour bands, mullions, and shop signs are 100% intact across `s1-plaza`, `s1-dusk`, `vincom-dusk`, and `rain-haiau`; parody landmarks (`VERYCOMMERCIAL MEGA MALL`, `VERYUNI`, `GIZMOPARK TOWER`, `QUÁN CÀ PHÊ BỒ NÔNG 2`, `VeryGoodSchool Main Gate`) and altered vehicles render cleanly with crisp reflections and shadows; `play_00_loading.png` shows `Last Bell at MegaBay Park` / `Loading VeryBigHomes MegaBay Park…`.
- **Save/reload (`tests/web_saves.mjs --mode game --page ~/novino-web-r9/site`):** Passed both **0 ms** (GizmoPark Lobby `[-610, 0.14, 621]`, `distM: 0.0`, `hourDiff: 0.002`) and **50 ms** (Hải Âu `[752.5, 0.125, 240]` + F5 hand save, `distM: 0.0`, `hourDiff: 0.004`) reload trials with **0 console errors and 0 exceptions**.
- **Integration fixes landed & re-verified (`37752fd`, `8f777ad`):**
  1. **Deferred-vehicle `Continue` position (`game/web.gd`, `game/main.gd`, `game/place/sandbox.gd`, `game/place/driving.gd`):** Part A's `fff1a6e` passed `copy["ride"] = {"seated": false}` without a `Transform3D` `pose`, which `ride.gd:restore()` ignored on its first guard, leaving `ride.seated == true` and dropping `Continue` at Sapphire start `[-430, 0.1, 120]`. Passing an explicit unseated empty-folder `pose` + `copy["trip"] = {}`, guarding `if ride.folder:` in `driving.gd:_safe_car()`, handling `parked` vehicles, preserving pending ride across Title autosave, and clearing it on New Game / hand load restored exact `[-610, 0.1, 621]` inside **GizmoPark Lobby** in `play_13_continued.png` with **0 console errors**.
  2. **OR-23 browser loading copy (`tools/web_head.js`):** Replaced remaining `Ocean Park` / `Vinhomes Ocean Park` strings with `MegaBay Park` / `VeryBigHomes MegaBay Park` (EN & VI).
  3. **Linux altered-vehicle flag & volume-aware save test (`tools/web.sh`, `tests/web_saves.mjs`):** Forwarded `${NOVINO_ALTERED_ANY:+--any}` in `tools/web.sh` (matching `tools/mac.sh`; x86_64 Linux matched 27/27 sources and 22/27 macOS lock hashes byte-for-byte, with 5 models differing only by cross-arch float rounding at identical triangle counts), and updated `tests/web_saves.mjs --mode game` to await lazy-volume `goto` completion before saving.

### Release Ten Combined Web Verification (`5561e3a2`, `v-305dc4910128`, 2027-01-02)

Built in `~/novino-web-r10` on `acer-aspire` (GTX 1650, `NOVINO_ATUM_LOCAL=~/Projects/novino-engine-r10`, `UV_THREADPOOL_SIZE=1`, `~/tools/heavy.sh`) after retiring `body.gd`, `roll.gd`, `skyline_web.gd`, `keep_web.gd`, `Web.mend_fronts()`, `textureQueryLod` patching, and 368 lines of `web_trim.gd`:

- **`tools/web_bench.mjs --mode play` (`~/novino-web-r10/bench-play`):** **0 console errors, 0 exceptions, 0 failed requests, `glErr = 0`, `strange = 0`**, `122.74 MB` first-visit transfer (25 reqs) / `0 B` warm (14 reqs), `258.4 MiB` Title JS heap, `1,046.5 MiB` Title VRAM, `1,680 MiB` fight VRAM, `914/914` precompiled programs, `maxPlayMs = 0.2 ms` (`0` pauses ≥ 5 ms). Visual inspection of `play_01_title_en.png`, `play_04_street_day.png`, `play_05_street_1830.png`, `play_06_fight.png`, `play_08_car.png`, `play_09_lake.png`, `play_10_rain.png`, `play_11_shop.png`, `play_12_lobby.png`, and `play_13_continued.png` confirmed crisp lake reflections, intact near walls and shopfronts, lawn blades/tufts, dusk lighting, rain streaks, fights, and GizmoPark Lobby Continue.
- **`tests/web_saves.mjs --mode game --page ~/novino-web-r10/site` (`~/novino-web-r10/bench-saves`):** Passed **0 ms** (`atum-keep:user://novino.auto`, `distM: 0`, `hourDiff: 0.002`) and **50 ms** (`atum-keep:user://novino.hand` + `auto`, `distM: 0`, `hourDiff: 0.004`) reloads, plus the **`novino-keep:` → `atum-keep:` one-time migration trial** (seeded legacy keys, cleared `atum-keep:*`, reloaded → migrated both keys cleanly with `hasSave: true`, **0 console errors, 0 exceptions**).

### Release Ten Round 11 Combined Web Verification (`cbe50e90`, `v-53492f55e09f`, 2027-01-02)

Rebuilt in `~/novino-web-r10` on `acer-aspire` (GTX 1650, `NOVINO_ATUM_LOCAL=~/Projects/novino-engine-r10` at `cbe50e90`, `UV_THREADPOOL_SIZE=1`, `~/tools/heavy.sh`) after retiring the Wish 12 & 13 stand-ins in `web_traffic.gd` (−320 net LOC), `web_walls.gd` (−620 net LOC), `walls.gd` (−122 net LOC), `finish.gd`, and `web.gd` (net −1,066 LOC in `game/`; cumulative Release Ten −2,027 LOC in `game/`):

- **`tools/web_bench.mjs --mode play` (`~/novino-web-r10/bench-play`):** **0 console errors, 0 exceptions, 0 failed requests, `glErr = 0`, `strange = 0`**, `122.73 MB` first-visit transfer (25 reqs) / `0 B` warm (14 reqs), `48.30 s` cold / `49.18 s` warm boot, **`234.9 MiB` Title JS heap** (`277.4 MiB` total), **`1,023.7 MiB` Title VRAM**, **`1,675.3 MiB` fight VRAM**, `914/914` precompiled programs, **`maxPlayMs = 0.1 ms` (`0` pauses ≥ 5 ms — no `tools/web_programs.json` refresh needed)**. Visual inspection of `play_01_title_en.png`, `play_04_street_day.png`, `play_08_car.png`, `play_09_lake.png`, `play_11_shop.png`, and `play_13_continued.png` confirmed crisp native `Boards` Vietnamese shop signs, intact near walls & shadows, clean car paint reflections, and exact `[-610, 0.1, 621]` GizmoPark Lobby Continue.
- **`tests/web_saves.mjs --mode game --page ~/novino-web-r10/site` (`~/novino-web-r10/bench-saves`):** Passed **0 ms** (`atum-keep:user://novino.auto` = 3,852 B, `distM: 0`, `hourDiff: 0.003`) and **50 ms** (`atum-keep:user://novino.hand` & `auto` = 3,852 B each, `distM: 0`, `hourDiff: 0.004`) reloads, plus the **`novino-keep:` → `atum-keep:` one-time migration trial** (`hasSave: true`, both keys migrated cleanly, `ok: true`, **0 console errors, 0 exceptions**).

## Ranked "What to Cut Next" (6-Worker Parallel Plan)

> Written for release eight. Since release nine `shops.gd`, `mirror.gd`, `water.gdshader`, `tufts.gd` and `skyline.gd` of `game/place` no longer exist. What they did is set in `finish.gd`, `ground.gd`, `turf.gd` and `rig.gd` as settings of the engine, so a cut in them is now a setting there.

Ranked by first-visit transfer, boot time, runtime shader pauses, and GPU/CPU frame cost (draws, triangles, shaders, page thread time). Workers 1–6 have **disjoint primary file ownership** except where explicitly noted in the collision table below.

| Rank | Cut | Measured Basis & Expected Saving | Files Touched | Collisions |
| --- | --- | --- | --- | --- |
| **1** | **Split `index.pck` into lazy `parts/` volumes (`regions.mjs` + `pack.mjs --volumes`) & strip duplicate assets** (129 raw source textures duplicated by `data/pictures/` = 32.9 MB, duplicate `data/ground/near.bin` = 3.74 MB, 26.1 MB AI car cabins+scans, non-prologue cars/bikes/cast/lookout/lobby deferred to `parts/`). | Today: **356–373 MB Br** first visit, **552 MB** MEMFS, **70.9 s** cold / **53.1 s** warm boot, **1.23→1.95 GiB** VRAM. Expected: **-255 MB Brotli first-visit transfer** (→ ~115 MB), **-355 MB unpacked MEMFS/JS heap**, cold/warm boot cut **~55–65%**. | `tools/web.sh`, `tools/web_preset.py`, new `tools/web_volumes.json`, `game/web.gd` (volume fetch hooks) | Shares `tools/web.sh` with Rank 3 & Rank 6; land Rank 1's `tools/web.sh` first or use separate config files. |
| **2** | **Fix & trim near building `fronts` / `walls` & `shell` WebGL 2 draw/triangle cost** (fix surface 0 `_solid` missing-walls WebGL 2 vertex/attribute bug; tune Web `fronts` reach 62 m → 42–48 m & `shade` 28 m → 20 m; cap `Boards.MOST` / sign atlas height ≤ 8192 px for broad GPU support). | Today: `street-day` pushes **1,704 main draws / 4.49 M tris** (`main` saves **+6.52 ms**), `street-night` **1,854 draws / 4.51 M tris**, `wordRows = 90` (11,520 px atlas). Expected: restores missing exterior walls + **-25–40% street draws & triangles** (-400 to -700 draws/frame). | `game/place/finish.gd`, `game/place/walls.gd`, `game/place/shops.gd` (plus engine wish if `fronts/boards.gd` or `cell.gdshader` needs a fix) | **Coordinate with `third round` lane** on `walls.gd` / `finish.gd` / `shops.gd`; disjoint from Ranks 1, 3, 5, 6. |
| **3** | **Foliage, lawn, sun-shadow & water budget on Web** (shorten `grove` near/mid/shade radii and disable sun-shadow casting on distant palm/hut LODs; halve or disable `tufts` blades under `Web.simple()`; reduce `water.gdshader` `ripples()` octaves 13 → 7 and `open_air()` rays 5 → 3). | Today: `lake-shore` `sun` pass pushes **900,508 shadow tris** costing **+8.22 ms median** (27% of frame); `leaves` adds **138–231 draws**, **304–363 K visible tris**, and **65–133 K shadow tris** in every outdoor view. Expected: **-5 to -8 ms** on lake shore & **-150–230 draws** on streets. | `game/place/turf.gd`, `game/place/tufts.gd`, `game/place/water.gdshader`, `game/place/ground.gd`, `game/place/rig.gd` (Web directional shadow distance/splits) | Disjoint from Ranks 1, 2, 4, 6; **coordinate with `third round` lane** on `water.gdshader` / `ground.gd`. |
| **4** | **Pre-record `programs.json` shader warm-up & enable `renderer.js` `parallelShaders` + `glCache`** (`ahead.js` + `KHR_parallel_shader_compile`, plus behind-curtain warm-up of cutscene/fight/traffic/rain materials via `fronts.rehearse()`). | Today: **320–383 boot links** + **427–476 play links** causing **45.9 ms max pause** (8 pauses ≥ 5 ms) and ~30–40 s of cold shader compile. Expected: **-35–55% cold shader boot time**, eliminates mid-play shader stalls (~0 play links). | `tools/web_head.js`, `tools/web.sh`, new `tools/web_programs.mjs` + `tools/web_programs.json`, `game/main.gd` (curtain rehearse) | Shares `tools/web.sh` with Rank 1; keep generator isolated in `tools/web_programs.mjs`. |
| **5** | **People / fight skinning, idle blend shapes, Brawl Practice background town & VRAM texture budget** (hide/pause main 3D town viewport while `_practice` `SubViewport` covers screen; skip unchanged facial blend-shape TF draws on static/idle fighters & spectators; apply fourth-round `pack.mjs --plain-scripts --vram-budget --coverage` + cap crowd/visitor counts on Web). | Today: `fight` pushes **2,134 draws / 5.23 M main tris / 670 K shadow tris** (main town still renders behind `_practice`!), **70 blend-shape + 16 skin draws** costing **+5.90 ms median** (~18% of fight frame), and **1,948 MiB peak VRAM**. Expected: **-50–70% Brawl Practice draws/tris**, **-4 to -6 ms** on fight skinning/shapes, **-400–600 MiB VRAM**. | `game/place/sandbox.gd` (`_practice` hides town viewport), `game/place/arena.gd`, `game/place/people/stock.gd`, `game/place/wardrobe.gd`, `tools/web_coverage.json` | **Coordinate with `people close-up` lane** on `game/place/people/*`; disjoint from Ranks 1–4 & 6 except 1 flag in `tools/web.sh`. |
| **6** | **Web vehicle & traffic fleet / reflection budget** (cap `fleet.most` to 1–2 on Web, strip `cabin.glb.bin` from AI traffic cars, disable or coarsen `ReflectionProbe` `_paint_at_speed` updates on Web where `skyline` already reflects). | Today: `traffic-ride` pushes **1,562 WebGL draws** (`307` sun draws, `25` glow, `70` UI) with `reflections` = **43 draws / 41.5 K tris** and `glass` = **47 draws / 42.8 K tris**, plus **26.1 MB** of unused AI car cabins/scans. Expected: **-15–25% traffic draws & shadow cost**, removes 6-face probe spikes while riding. | `game/place/life.gd`, `game/place/driving.gd`, `game/place/finish.gd` (`_paint_at_speed` only) | Slight overlap with Rank 2 on `game/place/finish.gd` (Rank 2 owns `setup()`, Rank 6 owns `_paint_at_speed()` — or keep `_paint_at_speed` in `driving.gd`). |

### Safe 6-Worker File Assignment (Zero File Collisions)
- **Worker A (Rank 1 — Volumes & Deduplication):** `tools/web_volumes.json`, `tools/web_preset.py`, `game/web.gd` (volume hooks).
- **Worker B (Rank 2 — Fronts `_solid` WebGL Fix & Wall Budget):** `game/place/finish.gd` (`setup`), `game/place/walls.gd`, `game/place/shops.gd`.
- **Worker C (Rank 3 — Foliage, Sun Shadows & Water):** `game/place/turf.gd`, `game/place/tufts.gd`, `game/place/water.gdshader`, `game/place/ground.gd`, `game/place/rig.gd`.
- **Worker D (Rank 4 — Shader Warm-up & `glCache`/`parallelShaders`):** `tools/web_head.js`, `tools/web_programs.mjs`, `game/main.gd`.
- **Worker E (Rank 5 — Fight Skinning/Shapes, Practice Viewport & VRAM Budget):** `game/place/sandbox.gd`, `game/place/arena.gd`, `game/place/people/stock.gd`, `game/place/wardrobe.gd`, `tools/web_coverage.json`.
- **Worker F (Rank 6 — Traffic Fleet & Driving Reflections):** `game/place/life.gd`, `game/place/driving.gd`.
- **Single integration touchpoint:** `tools/web.sh` (Workers A, D, E append CLI flags sequentially after Worker A lands).
