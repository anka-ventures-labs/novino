# On a small crowded screen the gas is moved

`touch.gd` from 5f5f0c42 on moves buttons apart where a small window has them on top of each other (`_settle`). Who comes first in the table stays, who comes later moves. On 667 x 375 points with a stick, two near buttons, a far one and five along the top, that was the large button: the gas went from under the thumb to the upper edge, over the pills of the picture.

Novino puts its large buttons first in the table (`game/place/actions.gd`, `ORDER`) and is safe by that.

**Wished for:** `_settle` takes `main` first, then `near`, `far`, `side` and `top`, whatever the order of the table. Nothing should move the button under the thumb.
