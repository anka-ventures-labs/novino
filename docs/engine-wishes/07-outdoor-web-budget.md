# Browser budgets for water ripples/rays, plant far shadows, and `Spread` shadow proxies

## Symptom
In WebGL 2 / Compatibility (`gl_compatibility`, single-threaded) on a GTX 1650:
1. **`roadside/spread.gd`** reuses the full visible mesh and the visible block size (`side = clampf(seen * 0.6, 48, 200)`) for `SHADOWS_ONLY` nodes when `cast_to < seen`. At Ocean Park's lagoon (`lagoon-beach`, `title-pier`), thatched huts (`seen = 700`, `~900+` tris each) and slatted loungers (`seen = 300`, `~450+` tris each) stay in 180–200 m blocks (`visibility_range_end = 196–210 m`), contributing **598,078 shadow triangles (65 % of all shadow triangles)** at `lagoon-beach` and **838,612 shadow triangles (76 %)** at `title-pier`.
2. **`planting/grove.gd`** always adds `SHADOWS_ONLY` duplicates of all far 320 m billboard blocks (`far_shadows`) and casts sun shadows for low ground-cover plants (`< 0.65 m`), adding 9–14 shadow draws and 25,000–40,500 shadow triangles in every outdoor view even past `shade`.
3. **`lagoon/still.gdshader`** hardcodes 13 ripple wave octaves in `ripples()` and 5 open-air reflection rays in `anka_water_open_air()`, with no setting on `lagoon/lagoon.gd` to choose lighter counts (e.g. 7 octaves and 3 rays) on WebGL 2.

## Wished for
- `lagoon/lagoon.gd` + `lagoon/still.gdshader`: `ripple_octaves` (default `13`, `ANKA_WATER_RIPPLES`) and `sky_rays` (default `5`, `ANKA_WATER_RAYS`), scaling wavelength ratio and amplitude automatically so total wave slope and Cox–Munk glitter match.
- `planting/grove.gd`: `far_shadows` (default `true`) and `min_shadow_height` (default `0.0`) in `DEFAULTS`.
- `roadside/spread.gd`: optional `shadow_mesh` and `shadow_block` arguments to `Spread.lay()` so heavy props (huts, loungers) can cast shadows with a low-poly proxy mesh in tighter spatial cells without splitting visible batches.

The patch (`07-outdoor-web-budget.patch`) applies cleanly to `origin/integrate/fifth-round` (`2039bec4`) and `0191d3ab` (all four files are identical between both commits). With default values, desktop Forward+ is completely unchanged.

## Workaround in Novino
`game/place/web_trim.gd` (driven by `Web.outdoor_budget()` in `game/web.gd`, active only when `Web.simple()` is true) replaces hut and lounger shadow blocks with low-poly proxies in 48 m / 36 m cells, collapses `grove` variants and disables far-billboard and `< 0.65 m` shadows, trims `lawn` / `tufts`, and patches `lakes._water_shader` via `Web.patch_shader()`. Measured in Chrome WebGL 2 on GTX 1650 (`tests/web_views.json`), this cuts sun-shadow triangles by **72.4 %** at `title-pier` (`1,248,532 -> 344,124`) and **62.1–73.2 %** at `lagoon-beach` (`1,040,904 -> 394,884` Godot; `883,038 -> 237,018` WebGL `sun` pass), and cuts `s1-plaza` by **175 Godot draws / 270 WebGL 2 draws** (`1,838 -> 1,568`). It can be shrunk or deleted once these settings land in Atum World.
