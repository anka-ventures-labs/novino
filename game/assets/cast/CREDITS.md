# The twenty people of the cast and the ten of the street

Heads, clothes, hands and shoes come from the Microsoft Rocketbox Avatar Library, https://github.com/microsoft/Microsoft-Rocketbox, commit
`0943055db6ec570bcef9f2c8b41c9e5467c808f9`, MIT License, copyright (c) 2020 Microsoft. The licence stands below.

Nobody here is a scan or a portrait of a real person of Hanoi. Each head is mixed from two of the library's adult heads and then reshaped by hand-set numbers.
`tools/people/faces.py` (`FILES` and `PEOPLE`) names the two sources of every head, and `tools/people/dress.py` (`OUTFITS`) names the avatars that every outfit
is cut from. The ankle boots with a heel (`f_belt`) are those of the library's `Female_Adult_08`, whose tee and trousers they are worn with. The courier's vest (`m_courier`) was made by `tools/people/courier.py` from numbers, over the shape of our own polo. The shapes of the face, for expressions and speech, come from the same library's `Business_Male_04_facial` and `Female_Adult_11_facial` (`tools/people/moods.py`). English badges, a maker's stitching, a figure on a tee and pictures on two arms were removed.

Hair, eyebrows, eyelashes, the ties, the collars, cuffs, skirt and shorts of the school uniform with its emblem, the strand picture (`strands.webp.bin`) and the thirteen weaves (`weave.webp.bin`) were made by the programs in
`tools/people` from nothing but numbers. The method for heads, hair and light was first written for *Veil* and *Atum World*, which belong to the same owner as
this game. No picture, scan or model of those two projects is in this folder.

All files end in `.bin` so that Godot neither converts them nor leaves them out of a build. `docs/PEOPLE.md` describes the format and how to build them again.

## MIT License

Copyright (c) 2020 Microsoft

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
