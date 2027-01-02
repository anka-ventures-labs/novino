extends RefCounted
## Whether fingers play now, and what room they leave: one for all screens of Novino, as `Kit.hand`. place/fingers.gd keeps it, every screen asks it and lays itself out anew
## when it says `changed`. While a keyboard, a mouse or a gamepad plays, `on` is false and every screen stands as it always did.

signal changed

## The last thing that touched the game was a finger.
var on := false
## The size of the picture, in the units in which screens are laid out.
var room := Vector2(1280, 720)
## What a notch or round corners take from the left, the top, the right and the bottom.
var cut := Vector4.ZERO
## How many of those units a point has: 1 on a phone, a little more on a tablet.
var px := 1.0
## Little height, as on a phone that lies on its side.
var low := false
## What the thumbs cover at the lower edge, from the left and from the right.
var thumbs := Vector2.ZERO
## What the buttons at the upper edge cover from the right, and how far down.
var top := Vector2.ZERO
## Where the buttons stand in this moment, in units of the picture.
var places := []

const MARGIN := 12.0
## Nothing that a finger presses is smaller, in points.
const LEAST := 44.0


func take(is_on: bool, its_room: Vector2, its_cut: Vector4, its_px: float) -> void:
	if is_on == on and its_room.is_equal_approx(room) and its_cut.is_equal_approx(cut) and is_equal_approx(its_px, px): return
	on = is_on
	room = its_room
	cut = its_cut
	px = its_px
	low = on and room.y / px < 540.0
	changed.emit()


## What the controls of this moment cover. Words and prompts stand between the thumbs.
func covers(its_thumbs: Vector2, its_top: Vector2) -> void:
	if its_thumbs.is_equal_approx(thumbs) and its_top.is_equal_approx(top): return
	thumbs = its_thumbs
	top = its_top
	if on: changed.emit()


## The part of the picture that nothing cuts off, with so much left free around it.
func safe(margin := MARGIN) -> Rect2:
	return Rect2(Vector2.ZERO, room).grow_individual(-maxf(cut.x, margin), -maxf(cut.y, margin), -maxf(cut.z, margin), -maxf(cut.w, margin))


func least() -> float: return ceilf(LEAST * px)
