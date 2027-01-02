# Browser budgets for player-vehicle light shadows, cabin mirrors, and reflection probe cadence

## Symptom
In WebGL 2 / Compatibility (`gl_compatibility`, single-threaded) on a GTX 1650:
1. **`streets/ride.gd` + `vehicles/car.gd`** (`fleet.gd:42` notes *"A car that somebody drives is not in here and throws its own"*): the player's own vehicle casts sun shadows from its full multi-mesh `body.glb.bin` + `cabin.glb.bin` every frame (`vinfast_vf7`: 341,938 tris / 66 meshes × 2 cascades; `vinfast_evo200`: 86,630 tris / 51 meshes × 2 cascades), adding **~991,000 shadow triangles and ~219 WebGL sun draws per frame** while driving the VF 7.
2. **`surroundings.gd`** hardcodes `_rest = 9`, a `0.02` relative light threshold, and `PAINT` individual vehicle copies in `cull_mask`. Combined with `finish.gd:_paint_at_speed()` and `ground._shaded()` marking `_light = -1.0` across building gaps, driving triggers **2–7 full 6-face cubemap captures per 5 seconds** (`1,570–1,750` extra draws and `6–7.3 M` extra triangles in a single frame, producing `133–307+ ms` frame spikes on WebGL 2).
3. **`vehicles/car.gd` + `vehicles/mirrors.gd`** hardcodes `mirrors.setup(body, plan.mirrors)` (`across = 320`, `reach = 650.0`, `every = 1`, with `Surroundings.SMALL`), leaving no `car.open(..., with)` options to throttle cabin rear-view mirror `SubViewport`s on WebGL 2 without poking `car.mirrors.views` post-setup.

## Wished for
- **`streets/ride.gd` + `vehicles/car.gd`:** `ride.light_shadows` (default `false`) and optional `shadow_mesh` / `shadow_material` in `car.open(..., with)` so the player's own vehicle can cast a 1-draw `SHADOWS_ONLY` shadow from `fleet.distant.models[path].shade` (matching AI traffic cars' `fleet.light_shadows`).
- **`surroundings.gd`:** `min_frames` (default `9`), `light_change` (default `0.02`), and `include_paint` (default `true`) so WebGL 2 builds can configure sparse reflection probe cadence and exclude per-vehicle `PAINT` copies cleanly without mutating private `_rest`, `_at`, `_light`, or `_spots`.
- **`vehicles/car.gd` + `vehicles/mirrors.gd`:** optional `mirror_every` (default `1`), `mirror_across` (default `320`), `mirror_reach` (default `650.0`), and `mirror_small` (default `true`) forwarded from `car.open(..., with)` into `mirrors.setup()`.

The patch (`12-web-traffic-and-reflections.patch`) applies cleanly with `git apply --check` on both `origin/integrate/fifth-round` (`2039bec4`) and `0191d3ab`. With default values, desktop Forward+ rendering is completely unchanged.

## Workaround in Novino
`game/place/web_traffic.gd` (active only when `Web.simple()` is true, hooked in `life.gd` and `finish.gd`) attaches a 1-draw `SHADOWS_ONLY` child reusing `fleet.distant.models[ride.folder].shade` on `ride.car._model`, tunes `car.mirrors` via `main.parts.driving`, and gates `finish.mirror` updates to teleports or `>=85 m` + `>=300` frames while stripping `Surroundings.PAINT`. In alternating `old, new, new, old` Chrome WebGL 2 benchmarks on GTX 1650, this cuts VF 7 driving shadow triangles by **67.0 %** (`1,625,804 -> 536,738`), cuts total draws by **-302.5** (`1,094 -> 791.5`), eliminates **100 % of mid-ride 6-face probe spikes** (`6.5 -> 0`), and cuts drive frame times from **71.2 -> 43.7 ms p50** and **195.5 -> 79.2 ms p99** (`max 306.8 -> 99.1 ms`). It can be shrunk once these options land in Atum World.
