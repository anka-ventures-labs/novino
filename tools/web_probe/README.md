# Looking into the browser build's drawing from inside the page

Made to find why near walls were missing in Chrome (`docs/WEB.md`, `docs/engine-wishes/06-bills-loop.md`). Kept because the next fault of this kind will need the same steps. Nothing here is part of the game or of its build.

`probe.mjs` serves a published page on 127.0.0.1, starts headless Chrome on the real card (no `--no-sandbox`), puts `hook.js` into the page before any of its scripts, waits for the title, sets one view of `tests/web_views.json` through `window.novino` (`?harness=1`) and runs one experiment module. Chrome is closed at the end of each run.

```
~/tools/heavy.sh xvfb-run -a -s "-screen 0 1280x720x24" \
    node tools/web_probe/probe.mjs --page ~/novino-web/site --view s1-plaza --exp tools/web_probe/check_depth.mjs --out ~/.cache/novino-probe/out/check
```
Further options: `--angle vulkan` (another way from Chrome to the card), `--flags "..."` (more Chrome flags), `--query a=1` (added to the page's address), `--view none`.

`hook.js` wraps the WebGL 2 calls on the prototype and keeps the untouched functions in `O` for its own work, because the page's scripts (`renderer.js`, `ahead.js`) wrap them again. It names the programs of the fronts by their text (`SOLID` walls, `PANES`, `CLEAR`), and asks each for `gl_Position` as transform feedback before it is linked. On demand, for the draws of those programs in one frame, it can:
- record the state of each draw (`state`), its attributes, uniform blocks and textures (`deep`, `grab`);
- read `gl_Position` back (`tf`, and `tfRun` inside `tests`): the store is filled with -777 first, so "wrote nothing" and "wrote noughts" differ;
- at one draw, try other programs, changed state, or the same texts linked anew with an edit (`tests`: `others`, `states`, `edits`);
- change state for all draws of a kind while pictures are taken (`W.mods`), or edit every shader text on its way to the driver (`W.edits`).

| Module | Question |
| --- | --- |
| `check_depth.mjs` | Do the walls' depth and shadow programs draw at all? Prints `draws` or `NOTHING` for each, beside the panes'. |
| `states.mjs` | Which programs draw the fronts in a frame, with what state; what changes when the walls' colour draws ignore depth. |
| `positions.mjs` (+ `positions_check.py`) | Where do the corners land, and is that where the instance and camera data say. |
| `swap_programs.mjs` | Is it the program or the draw: one program at another's draw. |
| `halve_places.mjs` | Which of the places where two fragment texts differ decides. |
| `halve_statements.mjs` | Which statement of the deciding branch; which piece of GL state. |
| `try_mend.mjs` | A mend as an edit of every text, tried before any build: picture and read-back. |
| `views.mjs` with `--hook tools/web_probe/no_hook.js --view none` | Pictures of a few views (`PROBE_VIEWS=s1-plaza,s1-dusk`) with nothing of the drawing touched, and what the page reports. A few per run: the page holds less of the town, which matters on a full machine. |
| `grab.mjs`, `replay/` | One draw taken out of the game and drawn again on a page of its own with variants of its texts. |

What the first hunt taught:
- No GL error and a clean link say nothing. A program can link and draw nothing.
- Occlusion queries never answered inside the running game; transform feedback did.
- A page of one's own with the same texts and inputs did not show the fault. Test inside the game first.
- A run takes three to four minutes of loading; put many questions into one run.
- The page with the whole game takes about 2.5 GB in Chrome. `~/tools/heavy.sh` starts a job at 1500 MB free and stops it below 450 MB, so a neighbour's job that starts a minute later ends the run. `when_room.sh 2800 COMMAND` waits for more room first.
