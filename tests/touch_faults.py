#!/usr/bin/env python3
"""Puts faults into the touch controls by hand, one after the other, and sees that tests/test_touch.gd finds each of them.

    NOVINO_MAC=here sh tools/mac.sh sync
    python3 tests/touch_faults.py ~/novino-run/lanes/LANE GODOT [PART OF A NAME or FROM-TO]

It changes the copy in the run folder only and puts every file back. A fault that nobody notices is printed, and the exit code is 1.
"""
import pathlib
import re
import subprocess
import sys

# What is wrong then, the parts of the test that should notice, the file, what stands there and what is put in its place.
FAULTS = [
    ("the horn has no button", "every", "place/actions.gd", '"group": "Car", "touch": "near", "icon": "horn"', '"group": "Car", "icon": "horn"'),
    ("gas and brake are swapped", "together", "place/actions.gd", 'strength("gas", "car") - strength("slow", "car")', 'strength("slow", "car") - strength("gas", "car")'),
    ("a thumb cannot run", "every", "place/actions.gd", '"group": "Move", "hint": true, "touch": "edge"', '"group": "Move", "hint": true'),
    ("the large button in a fight is heavy", "every", "place/arena.gd", '_pressed[id] = true', '_pressed["heavy"] = true'),
    ("F grabs nothing any more", "desk", "place/actions.gd", '{"id": "grab", "keys": [KEY_F]', '{"id": "grab", "keys": [KEY_G]'),
    ("the left mouse button does not strike", "desk", "place/actions.gd", '"mouse": [MOUSE_BUTTON_LEFT]', '"mouse": [MOUSE_BUTTON_RIGHT]'),
    ("two actions on a button", "table", "place/actions.gd", '"word": "help.prop", "touch": "far"', '"word": "help.prop", "touch": "main"'),
    ("a picture that nobody drew", "table", "place/actions.gd", '"icon": "horn"', '"icon": "hooter"'),
    ("the view does not turn", "every", "place/fingers.gd", "\ttouch.looked.connect(turn)\n", ""),
    ("the view turns the town and not the fight", "every,together", "place/fingers.gd", "who.yaw -= by.x", "main.yaw -= by.x"),
    ("the picture keeps the size of a desk", "wakes", "place/fingers.gd", "\tScreen.fit_points(window, 1280.0, 360.0, density)\n", ""),
    ("the picture keeps the size of a phone", "after", "place/fingers.gd", "\t\tScreen.unfit(window)\n", ""),
    ("a letter in a question", "questions", "ui/kit.gd", 'if hand.on and text.begins_with("[")', 'if false and text.begins_with("[")'),
    ("the mission shines through a paper", "screens", "place/fingers.gd", "not (host.artifact.visible or host.menu.visible", "not (host.menu.visible"),
    ("practice is drawn in points", "wakes", "place/sandbox.gd", "_stage.size = get_window().size", "_stage.size = Vector2i(Kit.hand.room)"),
    ("an upright phone plays on", "stands", "place/fingers.gd", "upright = points.y > points.x", "upright = false"),
    ("turning starts a game that was stopped", "stands", "place/fingers.gd", "_paused = not get_tree().paused", "_paused = true"),
    ("the end of a fight uses something", "changes", "place/fingers.gd", 'elif to == "foot" and touch.state == "fight": out["settles"] = 0.7', "elif false: pass"),
    ("the first tap takes a card away", "cards", "place/fingers.gd", 'if to in ["scene", "card"]: out["settles"] = 0.6', 'if to in ["scene", "card"]: out["settles"] = 0.0'),
    ("the first tap goes on in a cutscene", "films", "place/fingers.gd", 'if to in ["scene", "card"]: out["settles"] = 0.6', 'if to in ["scene", "card"]: out["settles"] = 0.0'),
    ("one tap skips", "films", "place/sandbox.gd", "\t\tcinema.request_skip()\n", "\t\tcinema.skip()\n"),
    ("a tap does not go on", "films", "place/sandbox.gd", "\t\tcinema.hurry()\n", "\t\tpass\n"),
    ("prompts are only looked at", "prompts", "place/fingers.gd", 'touch.prompts = host.hud.tappable() if', "touch.prompts = [] if"),
    ("the seat uses what walkers use", "prompts", "place/fingers.gd", 'if row[1] == "use": row[1] = "right"', "if false: pass"),
    ("a tap on a thing does nothing", "prompts", "place/fingers.gd", "\tif id: main.hud.press(id)\n", ""),
    ("letters stay on the prompts", "prompts,language", "ui/hud.gd", "_does(prompt) if Kit.hand.on", "_does(prompt) if false"),
    ("buttons of the fight over the menu", "fights,screens", "place/fingers.gd", "if host.menu.visible or", "if"),
    ("an answer under a thumb that still taps", "questions", "ui/choice.gd", "_since >= SETTLES", "true"),
    ("lists do not move", "screens", "addons/anka_world/interface/pulled.gd", "\t\t\t_pull(_at.y - at.y)\n", "\t\t\tpass\n"),
    ("pulling a list changes the sliders", "screens", "addons/anka_world/interface/pulled.gd", "if event.pressed and is_visible_in_tree() and _slider_at(make_input_local(event).position): get_viewport().set_input_as_handled()", "pass"),
    ("pulling a list presses a button", "screens", "addons/anka_world/interface/pulled.gd", "if _means == \"pull\": propagate_notification(NOTIFICATION_SCROLL_BEGIN)", "pass"),
    ("the buttons keep the other language", "language", "place/hud.gd", "row.says = Actions.says(loc, row)", "row.says = row.says"),
    ("keys are helped to aim", "aims", "place/fighter_host.gd", "_blow = thumb and ", "_blow = "),
    ("a dodge is helped to aim", "aims", "place/fighter_host.gd", 'not pressed.get("dodge", false) and ', ""),
    ("a thumb is taken at its word", "aims", "place/fighter_host.gd", "return _meant(wish) if _blow else wish", "return wish"),
    ("a lost finger is not let go", "lost", "addons/anka_world/interface/touch.gd", "\tfor i in _fingers.keys(): _end(i, true)\n", ""),
]


def main():
    lane, godot = pathlib.Path(sys.argv[1]), sys.argv[2]
    wanted = sys.argv[3] if len(sys.argv) > 3 else ""
    missed = 0
    span = re.fullmatch(r"(\d+)-(\d+)", wanted)
    for name, parts, file, old, new in FAULTS[int(span[1]):int(span[2])] if span else [row for row in FAULTS if wanted in row[0]]:
        path = lane / file
        was = path.read_text()
        assert was.count(old) >= 1, f"{file} has no {old!r} any more"
        try:
            path.write_text(was.replace(old, new))
            ran = subprocess.run([godot, "--headless", "--audio-driver", "Dummy", "--path", str(lane), "--script", "res://tests/test_touch.gd", "--", "--only", parts],
                                 capture_output=True, text=True, timeout=2100, errors="replace")
        finally:
            path.write_text(was)
        out = ran.stdout + ran.stderr
        why = [line for line in re.findall(r"^ERROR: (.*)", out, re.M) if line.split(":")[0] in parts.split(",")]
        broken = re.findall(r"^SCRIPT ERROR: Parse Error.*", out, re.M)
        noticed = ran.returncode != 0 and why and not broken
        missed += not noticed
        print(f"{'noticed' if noticed else 'MISSED '}  {name}: {(broken or why or ['nothing'])[0][:150]}", flush=True)
    print("TOUCH FAULTS " + (f"FAILED: {missed} not noticed" if missed else "OK"))
    return bool(missed)


if __name__ == "__main__":
    sys.exit(main())
