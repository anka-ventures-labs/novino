# Engine wishes (Atum World patches)

Patches in this folder record upstream engine bugs found while building and verifying the browser version of *Novino* (`game/addons/anka_world` stays untouched as a pinned copy). Each patch is based on `origin/integrate/fifth-round` (`1f9f24de`) and is worked around in the game until landed upstream.

## 01-lawn-texturequerylod.patch

- **Symptom:** On Godot 4.7.2 Web / Compatibility (WebGL 2, GLSL ES 300), `addons/anka_world/planting/lawn.gdshaderinc` fails shader compilation at startup:
  `SHADER ERROR: Built-in function "textureQueryLod(sampler2D, vec2)" is only supported on high-end platforms.`
- **Failing case:** Export any project that loads `res://addons/anka_world/planting/lawn.gdshaderinc` with `PICTURED` defined under `renderer/rendering_method.web="gl_compatibility"`, open in WebGL 2 (Chrome 159), and inspect console errors when `finish.lawn` compiles.
- **Root cause:** `lawn.gdshaderinc` calls `textureQueryLod(turf, place).x` directly instead of `ANKA_SMALLER(turf, place)` from `addons/anka_world/smaller.gdshaderinc` (which `leaf.gdshader`, `far.gdshaderinc`, and `person.gdshaderinc` already use).
- **Game workaround:** `game/web.gd` (`patch_shader()`) rewrites `textureQueryLod(turf, place).x` to `ANKA_SMALLER(turf, place)` and prepends `#include "res://addons/anka_world/smaller.gdshaderinc"` when `turf.gd` patches `LAWN` under `Web.simple()`. Forward+ is unaffected.
