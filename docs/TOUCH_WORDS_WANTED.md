# Words wanted for touch

Nothing here is a final text. Only Neon writes words for *Novino*, and these places stand empty or show a picture alone until the words are in `story/loc/ui_en.json` and `ui_vi.json` under the key named here. No code has to change then: every key is asked for already, see [TOUCH.md](TOUCH.md).

Widths are for an 844 x 390 screen. "Letters" counts Latin letters with their marks, spaces included.

## Missing now: nothing says it yet

| Key | Where it stands | What it means | Room | Placeholder, English | Placeholder, Vietnamese |
| --- | --- | --- | --- | --- | --- |
| `touch.turn` | A dark screen over the whole game while the phone is upright, under a drawing of a phone that turns. The game waits. | Turn your phone on its side to go on. | Two lines of 30 letters | Turn your phone on its side | Xoay ngang điện thoại |
| `ui.set.touch_size` | Settings, first row for touch, beside a slider from 85 to 130 % | How large the buttons for the thumbs are | 26 letters | the engine's "Touch button size" stands there | Cỡ nút cảm ứng |
| `ui.set.touch_clear` | Settings, slider from 0 to 100 % | How much of the picture shows through the buttons | 26 letters | the engine's "See-through touch buttons" | Độ trong của nút |
| `ui.set.touch_left` | Settings, a tick box | Stick on the right, buttons on the left | 26 letters | the engine's "Left-handed touch" | Cho người thuận tay trái |
| `ui.set.touch_fixed` | Settings, a tick box | The stick stays in one place and does not come up under the thumb | 26 letters | the engine's "Stick stays in place" | Cần điều khiển đứng yên |
| `ui.set.touch_arrange` | Settings, opens the page on which the buttons are moved. Only with the next Atum World. | Move the buttons | 26 letters | the engine's "Move buttons" | Di chuyển nút |

The engine's own English words stand in the settings until the texts are there, in Vietnamese too. **So these five rows are English in the Vietnamese game and come first.** Atum World's tests have Vietnamese for them (`tests/anka_screens_words.json`); the placeholders above come from it.

The page on which buttons are moved also asks for `ui.touch.smaller`, `ui.touch.larger`, `ui.touch.reset` and `ui.touch.done` ("Smaller", "Larger", "Reset", "Done"), each on a button with room for 12 letters.

## Wished for: a short word under the picture on a button

The buttons bear pictures. A word under the picture helps whoever sees them for the first time, but the story's own words for the keys ("Equip / Throw Street Prop") are too long for a thumb. One or two short words, at most **8 letters a line, two lines**. Where no word comes, the picture stays alone, which is how the game is now.

| Key | On the button | Full text that the story has | Placeholder, English | Placeholder, Vietnamese |
| --- | --- | --- | --- | --- |
| `touch.use` | Large, on foot. Its prompt always says what it does here. | Use / Talk | Use | Dùng |
| `touch.ride` | On foot, beside a vehicle | Hop On / Borrow | Get on | Lên xe |
| `touch.strike` | Large in a fight, small on foot when somebody can be struck | Light Strike / Combo | Strike | Đánh |
| `touch.heavy` | Fight | Heavy Strike | Heavy | Mạnh |
| `touch.counter` | Fight, lights up when it is time | Counter / Guard | Guard | Đỡ |
| `touch.dodge` | Fight, lights up when it is time | Dodge / Slip | Dodge | Né |
| `touch.grab` | Fight, when something to hold lies near | Equip / Throw Street Prop | Grab | Nhặt |
| `touch.finish` | Fight, when the bar is full | Style Finisher | Finish | Dứt điểm |
| `touch.style` | Fight, once there is a second style | Switch Martial Arts Style | Style | Đổi võ |
| `touch.gas` | Large on a vehicle | none for a pedal | Gas | Ga |
| `touch.slow` | Vehicle: brakes, and goes backwards from a stand | none for a pedal | Brake | Phanh |
| `touch.brake` | Vehicle, the handbrake | Handbrake | Hand brake | Phanh tay |
| `touch.horn` | Vehicle | Horn | Horn | Còi |
| `touch.skip` | Cutscene, top right. Asks for a second tap. | Skip Cutscene | Skip | Bỏ qua |

The small buttons along the upper edge (menu, papers, camera, get off, self-driving, back to the vehicle) keep pictures alone: there is no room for a word.
