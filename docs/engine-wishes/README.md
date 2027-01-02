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
