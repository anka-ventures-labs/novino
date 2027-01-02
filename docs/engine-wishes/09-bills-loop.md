# The loop in `anka_bills` leaves near walls undrawn in Chrome

## Symptom
In a browser build (Godot 4.7.2, Compatibility, WebGL 2) in Chrome on an NVIDIA card (ANGLE over the NVIDIA OpenGL ES driver: `ANGLE (NVIDIA Corporation, NVIDIA GeForce GTX 1650/PCIe/SSE2, OpenGL ES 3.2)`, Chrome 159, Linux), every wall that `fronts/cell.gdshader` draws near the eye is missing: plain walls, bands, window frames, sign boards. Panes, rails and the far strips (`shell.gdshader`) stand. Near walls throw no shadow either. Nothing is reported: the programs compile and link, and no draw raises a GL error. With `apart` the walls alone are missing; without it the whole near cell is.

The same build in desktop Godot with `--rendering-method gl_compatibility` draws everything, but on Novino's test machine that run goes through Mesa's software renderer (llvmpipe under Xvfb), not through NVIDIA's driver, so it clears nothing but the text. On the card itself, the same page draws everything in the same Chrome with `--use-angle=vulkan` (ANGLE over Vulkan on the same card): the fault is in the way over OpenGL ES (`--use-angle=gl-egl`), which Novino's measuring tools take. Direct3D, Metal and desktop OpenGL on a card were not tested.

## Cause
`anka_bills` in `fronts/front.gdshaderinc` holds `for (int i = 0; i < 2; i++) { ... }`. `cell.gdshader` calls it from the branch of plain wall faces (`HAS_WALLS && (slot == 0 || slot == 1 || slot == 2 || slot == 5)`).

Godot's Compatibility renderer draws an opaque material with its own `vertex()` up to three times with variants of one shader: shadows, depth only (the depth prepass, on wherever the maker of the chip is not one of `PowerVR, Mali, Adreno, Apple`; a browser names none of them), and colour. The colour pass of a thing that went through the prepass does not write depth. Into the two depth variants Godot puts the whole `fragment()` although nothing of it is used there ("whatever is unused is optimized away anyway", `scene.glsl`).

With that loop in the fragment text, the depth-only and the shadow program of the walls link and then draw nothing in Chrome on that driver: no vertex leaves the vertex stage (transform feedback of `gl_Position` stays untouched), no error. The walls are in no depth buffer and in no shadow map. Their colour pass draws them at the right places without writing depth, and everything drawn later that lies behind them paints over them.

## How it was found
All in the running page of Novino at one street view, with a hook on the WebGL calls (`tools/web_probe/` in Novino, see `docs/WEB.md` there):
- `gl_Position` read back by transform feedback: colour program right, depth and shadow programs write nothing; the panes' three programs right.
- The walls' colour draws made to write depth themselves: every wall stands.
- At one wall draw, the panes' depth program in place of the walls': draws. The walls' depth program at a panes draw: nothing. So it is the program.
- The vertex texts of both are the same. Of the 13 places where the fragment texts differ, the branch above alone decides. Within it, the call of `anka_bills` alone decides.
- Linked anew in the page with one change each (walls' depth and shadow program alike):

| `anka_bills` | draws |
| --- | --- |
| as it is | no |
| call taken out | yes |
| one round (`i < 1`) | yes |
| `break` as first statement of the loop | yes |
| three rounds | no |
| counted in `float` | no |
| both `continue` taken out, or `break` in their place | no |
| no early `return` before the loop | no |
| the loop calling a function that holds its body | no |
| called with a plain height (no `anka_field` in the argument) | no |
| **two calls of a function that holds the body, no loop** | **yes** |

- No state of the draw changes it: clip control, bound textures, framebuffer, tests and masks, each put back to how GL starts.
- Not explained: the same two texts with the same inputs in a page of their own draw rightly. Something of the game's context takes part; which, is not known. Other loops of the fronts do no harm (the panes' programs hold the loop of `anka_shop`).

## Fix
`06-bills-loop.patch` (on `origin/integrate/fifth-round`, `2039bec4`; it also applies to the fourth round `0191d3ab`): the body of the loop becomes `anka_bill(..., float nth)`, and `anka_bills` calls it with `0.0` and `1.0`. The arithmetic is the same, `float(i)` was 0.0 and 1.0.

## A case that fails before it
No test of the engine shows it: it needs Chrome on such a card. In Novino: `node tools/web_probe/probe.mjs --page SITE --exp tools/web_probe/check_depth.mjs --out DIR` on a page built without the patch prints `NOTHING` for the walls' depth and shadow programs and `draws` for the panes'; with the patch all three print `draws`. A page of one program that fails would be better and does not exist yet.

## Does the fourth round have it
Yes. `anka_bills` and the branch that calls it are the same text in `0191d3ab` as in the fifth round, and `fronts.gd` there builds the walls' program from the same `cell.gdshader` (`_worded("cell", "ANKA_WALLS")`), so a game that takes its walls and shops from the engine's own settings gets the same dead depth programs in Chrome.

## Workaround in Novino
`game/web.gd` `mend_fronts()` makes the same change to the text of `front.gdshaderinc` before `game/place/shops.gd` builds the shaders from it, under the Compatibility renderer only. It stands aside as soon as the loop is gone. `tests/test_web_mend.gd` fails when the engine's text has changed so that the mend no longer fits.

## Worth a thought in the engine
- `driver/depth_prepass/enable.web=false` (already advised in `PLAYBOOK.md` for speed) would have hidden this for colour, not for shadows: the colour pass then writes depth itself.
- A depth-only or shadow variant whose `fragment()` cannot discard needs none of that text. `renderer.js` could empty the fragment `main()` of such programs: less to compile, and no dead text for a driver to stumble over. Tried in the page: with an empty fragment `main()` the walls' depth program draws.
