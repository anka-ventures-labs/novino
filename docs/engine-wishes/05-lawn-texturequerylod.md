# `lawn.gdshaderinc` calls `textureQueryLod` in WebGL 2

## Symptom
On Godot 4.7.2 Web / Compatibility (WebGL 2, GLSL ES 300), `addons/anka_world/planting/lawn.gdshaderinc` fails shader compilation at startup when `PICTURED` is defined:

```
SHADER ERROR: Built-in function "textureQueryLod(sampler2D, vec2)" is only supported on high-end platforms.
  at: (null) (res://addons/anka_world/planting/lawn.gdshaderinc:106)
```

## Failing case
Export any project that loads `res://addons/anka_world/planting/lawn.gdshaderinc` with `PICTURED` defined under `renderer/rendering_method.web="gl_compatibility"`, open the page in Chrome (WebGL 2), and check the console when `finish.lawn` compiles.

## Cause and fix
`lawn.gdshaderinc` calls `textureQueryLod(turf, place).x` directly instead of `ANKA_SMALLER(turf, place)` from `addons/anka_world/smaller.gdshaderinc` (which `leaf.gdshader`, `far.gdshaderinc`, and `person.gdshaderinc` already use). `05-lawn-texturequerylod.patch` (based on `origin/integrate/fifth-round`) includes `../smaller.gdshaderinc` and switches to `ANKA_SMALLER(turf, place)`.

## Workaround in Novino
`game/web.gd` (`patch_shader()`) prepends `#include "res://addons/anka_world/smaller.gdshaderinc"` and replaces `textureQueryLod(turf, place).x` with `ANKA_SMALLER(turf, place)` when `turf.gd` patches `LAWN` under `Web.simple()`. Forward+ is unaffected.
