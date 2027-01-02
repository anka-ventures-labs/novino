# One unit of a stretched screen is one point

A game that draws its interface for 1280 x 720 and lets Godot stretch it (`canvas_items`, `keep`) gets letters of 9 points and black bars on a phone. `Screen.point()` makes touch.gd's own buttons the right size then, but not the game's screens.

Novino sets `content_scale_size` to the window in points as soon as a finger plays, fills the whole glass (`expand`), gives `Screen.density` the same number, and puts both back with the first key (`game/place/fingers.gd`, `_fit`). Every screen can then say 44 and mean 44 points. Two things went wrong on the way and would again in the next game: setting the size sends `size_changed`, which comes back into the function that sets it, and on a tablet the unit has to be a little more than a point, or the picture is emptier than it was drawn.

**Wished for:** `Screen.fit_points(window, wide := 1280.0, low := 360.0)` and `Screen.unfit(window)` with exactly that, so that the next game does not find out by itself.
