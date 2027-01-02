# A finger that pulls the settings changes them

**What is wrong.** `Screen.roll()` gives a `ScrollContainer`, and the settings put sliders into it. A slider takes every finger that lands on it and jumps there. On a phone that lies on its side most of the settings page is sliders, so whoever wants to see what stands further down turns the music off or the letters large. Godot itself pulls a list only where the system reports a touch screen, so no test without a phone notices.

**What the patch does.** `interface/pulled.gd` is the window that `roll()` gives from now on. The finger decides with its first nine points: up and down pulls the list, across moves the slider under it, a tap sets it. The mouse that Godot makes out of the finger is kept from the slider. Mouse, wheel, keys and gamepad do what they did.

**The case.** `tests/anka_touch.gd` has a new part, `pulled`. Without the patch it says that the slider under the finger went from 20 to 65 and that the list did not move (two checks, in both games of the test); with it 6 checks pass.

Novino has its own copy of this until then: `game/ui/roll.gd`. It can go once its screens stand on `Screen`.
