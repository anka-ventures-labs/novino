# Browser Version of *Novino* (WebGL 2 / Compatibility)

*Novino* runs in a desktop browser using Godot 4.7.2's single-threaded WebAssembly export and the WebGL 2 / Compatibility renderer (`gl_compatibility`), requiring no cross-origin isolation (`SharedArrayBuffer` / COOP / COEP).

**Public cast only.** `tools/web.sh` always clears `ATUM_HUMANS` and `NOVINO_PRIVATE` and refuses to write inside the repository. The local server always binds strictly to `127.0.0.1`. Nothing is uploaded or deployed.

---

## Build, Run, and Verify

### Prerequisites
- Godot 4.7.2 Standard + Web export templates (`4.7.2.stable`, `web_nothreads_release.zip`)
- Node.js 20+ (22+ recommended for built-in WebSocket in `tools/web_bench.mjs`)
- Python 3
- Atum World engine checkout (`NOVINO_ATUM_LOCAL`, pinned to `577f2ebbbdbea24e322c1539ca37ac3f90792762`)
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
```

Pass `--chrome /path/to/chrome` or `--probe /path/to/probe.js` if not auto-detected. On Linux without a display server, prefix with `xvfb-run -a -s "-screen 0 1280x720x24"`.

---

## Architecture: Single Browser Boundary (`game/web.gd`)

All browser / Compatibility renderer decisions live behind `game/web.gd` so Forward+ desktop rendering and desktop tests remain unchanged:

- `Web.in_browser()` (`OS.has_feature("web")`) and `Web.simple()` (`RenderingServer.get_current_rendering_method() == "gl_compatibility"`).
- `Web.threaded()` (`not _browser`): single-threaded Web exports have no background worker threads, so `WorkerThreadPool` workloads in `main.gd`, `skyline.gd`, `lobby.gd`, `shopfronts.gd`, `taught.gd`, and `people/stock.gd` run incrementally per frame instead of blocking or spawning stalled worker tasks.
- `Web.adapt_shader(code)` and `Web.patch_shader(code, pairs)`: converts runtime-authored shaders (`wardrobe.gd`, `arena.gd`, `wheels_props.gd`) via `display/simple.gd`, lets `turf.gd` patch shaders already rewritten by `display/simple_files.gd`, and works around upstream `addons/anka_world/planting/lawn.gdshaderinc`'s `textureQueryLod` call (see `docs/engine-wishes/01-lawn-texturequerylod.patch`).
- `Web.can_quit()`: hides the Quit button in `game/ui/menu.gd` on Web.
- `Web.safe_text(text)`: replaces the 4 UI glyphs absent from bundled fonts (`◀ ▶ ↔ ★` -> `< > — *`) on Web where no system font fallback exists. All English and Vietnamese letters and diacritics (and `· — ’ • … ₫`) are covered natively by `be-vietnam-pro`.
- `Web.progress()`, `Web.ready()`, `Web.sync_language()`, `Web.default_language()`, `Web.on_page_hide()`: drive `shell.html`'s loading bar, bilingual page strings (`tools/web_head.js`, synced to F8 / Settings language), audio unlock hint, and `pagehide` / `beforeunload` autosave flush to IndexedDB (`user://`).
- `Web.attach_harness(main)`: opt-in `?harness=1` JS bridge used only by `tools/web_bench.mjs` for deterministic camera views, gameplay checks, and pass leave-out toggles.

### Branding and Icons
- `game/ui/icon.png` (256×256 PNG) uses the exact 480×480 crop of `game/ui/pier.png` (offset 704 left, 226 top) as the Mac app (`tools/mac_app.sh` remains untouched).
- `config/icon="res://ui/icon.png"` and `boot_splash/image="res://ui/pier.png"` in `game/project.godot` ensure `index.icon.png`, `index.apple-touch-icon.png`, and `index.png` show only *Novino* imagery with zero Godot branding.

### Compatibility Renderer Fixes Applied
- **Depth NDC Z** (`game/place/beams.gdshader`, `halo.gdshader`, `spray.gdshader`): reconstruct clip-space Z as `d * 2.0 - 1.0` under `#if CURRENT_RENDERER == RENDERER_COMPATIBILITY`.
- **Skyline reflection texture** (`game/place/skyline.gd`): uses `Image.FORMAT_RGH` (`RG16F`, linearly filterable in core WebGL 2) instead of `FORMAT_RGF` (`RG32F`), which WebGL 2 treats as texture-incomplete when sampled with `filter_linear` in `water.gdshader`.
- **Web project settings** (`game/project.godot`): `renderer/rendering_method.web="gl_compatibility"`, `anti_aliasing/quality/msaa_3d.web=0` (avoids WebGL 2 `glBlitFramebuffer` depth/stencil format warning on `hint_depth_texture` shaders), `anti_aliasing/quality/screen_space_aa.web=0`, `audio/general/default_playback_type.web=0` (Stream), `audio/driver/output_latency.web=130`.
- **Engine wish patch**: `docs/engine-wishes/01-lawn-texturequerylod.patch` (based on `origin/integrate/fifth-round`) fixes `textureQueryLod` in `addons/anka_world/planting/lawn.gdshaderinc`.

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
4. **Top single files:** `data/finish/fronts/records.bin` (21.08 MB), `vinfast_vf7/body.glb.bin` (12.31 MB), `data/pictures/efea19f6...bin` (10.70 MB, 8×1024² BPTC array), `model_y/body.glb.bin` (10.48 MB), `vinfast_vf8/body.glb.bin` (8.71 MB), `data/pictures/2c92daa9...bin` (8.23 MB), `data/pictures/c6a28bd1...bin` (8.02 MB), `vinfast_vf9/body.glb.bin` (7.73 MB), `data/pictures/11056f42...bin` (7.39 MB), `assets/sounds/everyday/sounds.bin` (7.36 MB).

### What the Title and Prologue Actually Need (~140 MB unpacked / ~95 MB compressed)

- **Required at Title + Prologue (`open_eighteen`):**
  - Engine + game scripts + UI + `pier.png` + `icon.png` + `everyday/sounds.bin` (~19 MB)
  - Core town metadata + pier/S1–S2 town sections (`~30%` of `data/town` + `data/finish` + `data/ground` without duplicate `near.bin`, ~55 MB)
  - Shared ground/wall/plant `data/pictures/` without raw duplicates (~50 MB)
  - 5 prologue cast members (`player`, `nam`, `khanh`, `duc`, `chu_hung`: 10.12 MB) + uniform clothing (~3 MB)
  - 1 scooter (`vinfast_evo200`, 3.64 MB) + at most 1–2 traffic cars (~12 MB)
- **Deferrable to lazy `parts/` volumes (~355 MB unpacked / ~255 MB Brotli saved on first visit):**
  - 19–20 non-prologue cars (`~125 MB`, including `21.1 MB` cabins)
  - 7 non-prologue bikes (`~21.4 MB`)
  - 15 non-prologue cast members (`42.94 MB`) + non-uniform outfits (`~6 MB`)
  - `assets/people/lookout/` (`13.41 MB`) + `assets/lobby/lobby.bin` (`5.47 MB`)
  - Raw source duplicates covered by `data/pictures/` (`32.91 MB`) + duplicate `near.bin` (`3.74 MB`) + unused `assets/finish/tropical_city/` (`6.79 MB`, verify before stripping)
  - Distant district town sections & non-prologue shop interior textures (~100 MB)

---

## Live Verification, Matched Views & Measurements

*(Populated after rebuilt Chrome + Forward+ matched run completes.)*
