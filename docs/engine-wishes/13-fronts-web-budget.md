# Browser budgets for building fronts far tiles, sign atlas readbacks, culling hysteresis, and sports-court batching

## Symptom
In WebGL 2 / Compatibility (`gl_compatibility`, single-threaded) on a GTX 1650 (Chrome 159, ANGLE OpenGL ES 3.2):
1. **`fronts/fronts.gd` (`_far()` / `_tile()`):** creates separate `_shell`, `_blind`, `_deck`, and rooftop-body (`bodies`) nodes for every ~310 m far tile (79 tiles in Ocean Park: 79 `_shell`, 79 `_blind`, 79 `_deck`, and 417 `bodies` = 654 permanent nodes), and leaves `cast_shadow = ON` on all 79 `_deck` roofs and all 417 `bodies` even after `boxes()` turns `cast_shadow = OFF` on `_strips`. Across wall-heavy views (`s1-plaza`, `s1-street`, `vinuni-arches`, `title-pier`), far rooftop bodies, roofs, and strips alone add **222–241 Godot draws (404–469 WebGL 2 draws)** and up to **33 K shadow triangles** in `s1-plaza`.
2. **`fronts/fronts.gd` (`_moved()` / `_gather_spared()` / `_lay_spared()`):** re-culls every `1.5 m` (`_STEP`) and re-uploads `many.buffer = buffer` for every visible `_seen_nodes`, `_shade_nodes`, and `_flats` MultiMesh on each movement even when the wall set for a mesh kind is unchanged; and still builds `_shade_nodes` within `_STEP` even when `shade == 0.0`.
3. **`fronts/boards.gd` (`draw()` when `by_hand` is true):** on WebGL 2 (no `RenderingDevice`), renders `AT_ONCE = 2` rows per frame and calls `get_texture().get_image()` twice per pair (**90 synchronous `glReadPixels` GPU stalls** totaling >580 ms with individual stalls up to **104–116 ms** during early walking), followed by an 11.8M-pixel GDScript byte loop in `_shining()`.
4. **`roadside/courts.gd` (`setup()`):** creates 4–6 individual `MeshInstance3D` nodes per court out to 420–900 m (968 nodes across 163 courts in Ocean Park), contributing **54 Godot draws (108 WebGL 2 draws)** in `s1-plaza` and up to ~198 draws in open views.

## Wished for
- **`fronts/fronts.gd`:**
  - `far_tile_merge` (default `1`) and `far_body_merge` (default `1`) before `setup()` to merge `N×N` far tiles for `_shell`/`_blind` and for rooftop `bodies`/`_deck` natively at build time.
  - `far_shadows` (default `true`) before `setup()` so far `_deck` roofs and rooftop `bodies` skip shadow casting when `boxes()` carries building shadows.
  - Configurable `move_step`, `turn_dot`, `cull_spare` hysteresis (defaulting to `_STEP`, `_TURN`, `_SPARE`), a per-wall `_wid` signature check in `_lay_spared()` / `_flats` to skip unchanged MultiMesh uploads, and `shade > 0.0` gating before populating `_shade_nodes`.
- **`fronts/boards.gd`:**
  - In `by_hand` mode, merge `looks` + `shines` into RGBA on the GPU via a `canvas_item` shader in `by_hand_strip_rows` strips (default `30` -> 3 `glReadPixels` instead of 90, zero GDScript pixel loop) with optional `by_hand_scale` (default `1.0`; e.g. `0.625` keeps 90 rows at `640×7200 <= 8192`).
- **`roadside/courts.gd`:**
  - Optional `batch_cell`, `surface_cell`, `shadow_cell`, and `shadow_reach` keys in `more` of `setup()` to merge court surfaces, props, nets, and fences into spatial batches with a tight `SHADOWS_ONLY` pass.

The patch (`13-fronts-web-budget.patch`) applies cleanly to `0191d3ab` (`git apply --check`). With default values, desktop Forward+ is completely unchanged.

## Workaround in Novino
`game/place/web_walls.gd` and browser-only overrides in `game/place/walls.gd` (driven by `Web.walls_budget()` in `game/web.gd`, active only under `Web.simple()`) batch far decks/bodies/strips and sports courts post-`setup()`, cap `finish` / `finish.grounds` / `finish.near` shadows, re-bucket dusk shop-spill glow quads (`finish._glows`), add `web_hysteresis` + `_wid` upload skip in `walls.gd`, and replace `boards.draw()` with `FastBoards` (`640×80` rows, 3 GPU-merged strips).

Verified in 4-turn alternating Chrome WebGL 2 measurements (`old1, new1, new2, old2`, GTX 1650, `0` errors / `glErr = 0` / `strange = 0`):
- **Godot / WebGL 2 draws:** `-393 / -700` (`-45%`) on `s1-plaza`, `-308 / -615` (`-39%`) on `s1-dusk`, `-228 / -366` (`-33%`) on `s1-street`, `-316 / -619` (`-42%`) on `vinuni-arches`, and `-385 / -704` (`-49%`) on `title-pier` (`0.00–2.55/255` matched pixel diff across all 7 views).
- **Sun-shadow tris:** `-141.7K` (`-32.5%` Godot / `-50.9%` WebGL sun) on `s1-plaza`, `-96.1K` (`-27.8%` / `-51.1%`) on `s1-street`, `-45.0K` (`-15.8%` / `-35.4%`) on `title-pier`.
- **Sign-atlas `glReadPixels` & VRAM:** `112 -> 25` calls (`-77.7%`), `2,204 -> 1,066 ms` total readback stall (`-51.6%`), `-51 MiB` steady VRAM (`-231 MiB` vs early-walk peak).
- **Driving buffer uploads:** `-36.5%` bytes (`26.64 -> 16.93 MiB`), `-19.1%` max per-frame calls (`624 -> 505`).

All Novino workarounds can be removed once these settings land in Atum World.
