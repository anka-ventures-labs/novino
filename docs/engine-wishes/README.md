# Wishes for Atum World

What a lane of Novino needed from the engine and built here, or found wrong there. Each patch is made on `integrate/fifth-round` and applies with `git apply`.

| Wish | Patch | A case that fails before it |
| --- | --- | --- |
| [A finger that pulls the settings changes them](01-pulled-list.md) | `01-pulled-list.patch` | `tests/anka_touch.gd`, part `pulled` |
| [A screen that has just come up takes the tap meant for the fight](02-settles.md) | none | described |
| [One unit of a stretched screen is one point](03-points.md) | none | described |
| [On a small crowded screen the gas is moved](04-crowded.md) | none | described |
| [`lawn.gdshaderinc` calls `textureQueryLod` in WebGL 2](05-lawn-texturequerylod.md) | `05-lawn-texturequerylod.patch` | Web export (`gl_compatibility`) fails shader compile at `lawn.gdshaderinc:106` |
| [In a browser the lakes mirror no town, and walking beside one stutters](06-skyline-in-a-browser.md) | `06-skyline-in-a-browser.patch` | Web export: the lake mirrors sky alone; `tests/test_skyline.gd` of Novino compares parts with the whole |
| [Browser budgets for water ripples/rays, plant far shadows, and `Spread` shadow proxies](07-outdoor-web-budget.md) | `07-outdoor-web-budget.patch` | Web export: `lagoon-beach` pushes 927K shadow tris (65% huts/loungers, 14% grove) and 13-octave/5-ray water |
| [Browser saves can be lost on close or reload](08-browser-saves.md) | `08-browser-saves.patch` | `tests/web_saves.mjs --mode raw`: 22/51 reloads lost or older, 5/5 `pagehide` saves lost |
| [The loop in `anka_bills` leaves near walls undrawn in Chrome](09-bills-loop.md) | `09-bills-loop.patch` | Chrome WebGL 2 over NVIDIA OpenGL ES (`--use-angle=gl-egl`): near walls drop depth & shadow passes silently |
| [`data/pictures/` duplicates raw sources on Web and needs `packed.json` MD5 fallback](10-pictures-web-wire-size.md) | `10-pictures-web-wire-size.patch` | Stripping raw sources while keeping `data/pictures/` fails `_name()` MD5 lookup |
| [Allow desktop builds to opt into `shelf.js` IndexedDB disk-backed packs](11-shelf-desktop-optin.md) | `11-shelf-desktop-optin.patch` | `window.atumWeb = { shelf: true }` leaves `window.atumShelf` undefined on desktop |
| [Browser budgets for player-vehicle light shadows, cabin mirrors, and reflection probe cadence](12-web-traffic-and-reflections.md) | `12-web-traffic-and-reflections.patch` | Web export: driving VF 7 submits ~991K extra player shadow tris/frame and 2–7 6-face `ReflectionProbe` spikes per 5 s |
| [Browser budgets for building fronts far tiles, sign atlas readbacks, culling hysteresis, and sports-court batching](13-fronts-web-budget.md) | `13-fronts-web-budget.patch` | Web export: 654 far-tile wall/roof/body nodes (`cast_shadow=ON`), 968 per-court meshes, 90 `glReadPixels` sign-atlas stalls, and redundant MultiMesh uploads while driving |
| [Veil's combat engine in `fighting/`, and how Novino adopts it](14-veil-combat-engine.md) | none: a design for Atum World's Row 14 rounds | Owner playtest of Combat Practice in Release Nine (OR-24): strikes are baked clips, hit-stop is one number, the fight camera is a 21-line follow |
