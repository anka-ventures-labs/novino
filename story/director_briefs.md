# Novino · Cutscene Director Briefs (for Claude Opus & Cinema Pipeline)

> **Purpose:** Gives Opus exact visual framing, MBP1 location anchors, lighting hours, blocking, emotional beats, and bilingual dialogue cues for every major cutscene — following Veil's place-frame camera discipline (`cinema.gd` + `cutscenes.json`, verified via `scene_views.gd` stills before approval).
> **Rule:** Every cutscene is skippable on a double-press, keeps the player's customized **Phong** appearance/wardrobe live, and ends smoothly back into gameplay or a crisp Mission/Act card.

---

## 0. Opening Cutscene · `open_eighteen` ("Happy 18th, Don't Mess Up")
- **Locations:** BlueGem B1.02 apartment interior (24F, morning light) → B1.02 drop-off plaza → VeryGoodSchool main gate (07:20, clear Hanoi morning, `hour: 7.3`).
- **Duration:** ~95 seconds (plus a 30-second playable Vibo200 ride to VeryGoodSchool embedded between Beat 2 and Beat 3!).
- **Shot Plan:**
  1. **Close-up (`fov: 28`, warm tungsten + window sun):** A slightly lopsided convenience-store cupcake with one birthday candle (`18`). Phong leans in and blows it out. Pan right to a yellow sticky note taped to the fridge over two crisp 500,000 VND bills (*"Con lớn rồi, giữ hạnh kiểm tốt đến lễ trưởng thành nhé."* / *"You're eighteen now — keep your conduct clean till graduation."*).
  2. **B1.02 Lobby / Plaza (`fov: 38`, tracking dolly):** Phong walks out in his VeryGoodSchool shirt (slightly untucked) and hops on his scuffed Vibo200. **Nam** jogs up holding a dented microphone stand and jumps on the pillion seat: *"Relax, bro. Fifth period we're legends."* → **Seamless handoff to playable 30-second scooter ride** to VeryGoodSchool gate with banter.
  3. **VeryGoodSchool Drop-Off Setup (`fov: 32` → `46` wide):** Phong parks two metres from **Cô Lan's** gleaming deep-blue **Very 8**. Cutaway macro (`fov: 24`): a thin fishing line twitches on the canopy overhang above. *SPLASH!* Twelve cans' worth of bright pink party foam + four orange cones cascade straight onto the Very 8's bonnet, speckling Phong's shoes.
  4. **The Frame-Up (quick 3-shot comic montage):**
     - **Khánh** steps cleanly into frame holding up his phone camera (*"Caught in 4K, {player}!"*).
     - **Đức** points dramatically in bright orange high-tops.
     - **Chú Hùng** screeches up in a BQL electric buggy, whistle clenched in his teeth (*"Unit Four, hold the north gate! Watch the flowerbeds!"*).
  5. **Smash Cut — Cô Lan's Office (`fov: 30`):** A red rubber stamp slams down onto the **VeryGoodSchool Probation Notice** (`probation_notice` artifact). Title drop over an aerial sweep from VeryGoodSchool across BlueGem towers to the Sparkle Salt Cove: **NOVINO · LAST BELL AT MEGABAY PARK**.

---

## 1. Act I Cutscenes
### `act1_start` — "The Tear in the Story"
- **Location:** Outside VeryGoodSchool front gate (`hour: 11.4`, bright midday).
- **Blocking:** Phong walks out folding the yellow Probation Notice. **Linh** leans against the low gate pillar, arms crossed, pretending to lecture him while slipping the grainy **BQL Gate-Cam Printout** (`gate_cam_slip`) into his notebook.
- **Camera:** Tight two-shot (`fov: 30`) cutting to an insert macro of the 06:55 CCTV timestamp and Đức's orange sneakers. Ends with Linh walking away over her shoulder: *"Don't make me bail you out twice."*

### `act1_end` — "Court Rules"
- **Location:** BlueGem Sports Court (`hour: 16.8`, golden late afternoon).
- **Blocking:** Đức sits propped against the chain-link fence catching his breath while two teammates groan beside a knocked-over water cooler. Phong crouches, picks up the crumpled gold **VIP Salt Cove Flyer** (`vip_lagoon_flyer`), flips it over to reveal the purple *"Bồ Nông Scooter Crew"* stamp. Distant BQL whistle echoes from BlueGem Boulevard — Nam waves frantically from an idling scooter.
- **Camera:** Low-angle hero pan (`fov: 34`) → insert on purple stamp → whip-pan to Chú Hùng's buggy rounding the corner → hard cut to Act I Complete Card.

---

## 2. Act II Cutscenes
### `act2_start` — "Turf at VeryCommercial"
- **Location:** VeryCommercial Mega Mall forecourt (`hour: 18.2`, dusk, shop signs glowing).
- **Blocking:** Six tuned VeryFast scooters roll into a neat crescent, headlights sweeping across Nam's homemade graduation posters taped to a bollard. **Tú "Throne"** steps off a matte-black Throne S, peels a poster clean off, and tosses it onto Phong's handlebars with a cocky grin.
- **Camera:** Low bumper-height tracking shot (`fov: 40`) along the row of spinning wheels → rising medium close-up on Tú's helmet visor flipping up.

### `act2_end` — "Bồ Nông Rides With Us"
- **Location:** VeryCommercial Mega Mall forecourt (`hour: 21.5`, night, neon signs & street lamps).
- **Blocking:** After the midnight race and 6-on-1 brawl, Tú sits on his scooter seat nursing his jaw, then bursts out laughing. He tosses a custom decal & spare keys to Phong, bumps fists, and points across the dark water of Vỏ Sò Lake toward the blazing glass spire of **GizmoPark Tower**. **Chi** leans against a nearby pillar spinning her dented aluminum baseball bat: *"Told you the money went to the tower."*
- **Camera:** Warm sodium-lit two-shot (`fov: 32`) pulling back into a dramatic wide over the lake framing GizmoPark's illuminated facade (`fov: 26`, slow push).

---

## 3. Act III Cutscenes
### `act3_start` — "The Angel Sponsor"
- **Location:** VeryUni gothic colonnade (`hour: 14.5`, crisp sun + arched shadows).
- **Blocking:** **Anh Long** leans across the hood of a spotless leased white **Very 9**, lecturing a bored cluster of freshmen about "synergy" while grabbing at **Trang's** camera strap because she snapped him arguing with Khánh. Phong steps smoothly between them, plucking Long's sunglasses off his nose and handing them back.
- **Camera:** High-contrast architectural wide (`fov: 36`) showing VeryUni's arches, dropping into crisp over-the-shoulder reverse shots (`fov: 28`).

### `act3_end` — "Under the Red Star"
- **Location:** GizmoPark Fountain Plaza (`hour: 20.4`, night — GizmoPark's red-and-gold holiday LED star blazing overhead!).
- **Blocking:** Long's leased Very 9 sits steaming with a crooked bumper and shattered headlights. Long groans on the fountain rim and pops the trunk. Phong pulls out the **Signed 68M VND Event Invoice** (`signed_invoice`). Smash cut to a phone notification ping: Nam blasts the photo into the *12A1 Class Group Chat*.
- **Parallel Cut (`Vỏ Sò Villa Gate`):** Khánh stares at his phone as 40 angry notifications explode across his screen, then barks into a walkie-talkie to double the BQL guards on every island bridge.
- **Camera:** Heroic low-angle silhouette of Phong against GizmoPark's glowing star (`fov: 34`) → punchy split-beat cut to Khánh's panicked face bathed in phone glow (`fov: 25`).

---

## 4. Act IV & Epilogue Cutscenes
### `act4_start` — "War Council in the Alley"
- **Location:** Chú Tám's Old Village garage shack (`hour: 19.0`, warm hanging tungsten bulb).
- **Blocking:** Phong's customized ride sits center frame. Around it stand Nam (checking his PA cable), Tú & two Bồ Nông riders, Đức (if reconciled), whichever romance partners Phong bonded with (Linh, My, Chi, Trang), and Chú Tám wrapping white boxing tape around Phong's knuckles one last time: *"Remember the centerline. And don't break anything expensive."*
- **Camera:** Intimate circular dolly (`fov: 32`, warm amber light) catching every ally's face before cutting to Phong tightening his fist.

### `act4_end` — "Last Bell on the Pier" (3 Conditional Branches)
- **Location:** Sparkle Salt Cove white sand, palm huts, and round pier (`hour: 19.8`, string lights + fireworks reflecting on salt water).
- **Branch A (`broadcast_receipts`):** Nam jams an HDMI cable into the stage booth; the 68M invoice blows up 10 metres tall behind Khánh mid-speech. The whole graduating class erupts laughing; **Cô Lan** steps forward, reads the foam line item, and rips Phong's yellow Probation Notice cleanly in half.
- **Branch B (`clean_pier_fight`):** After a crisp 1-on-1 bout on the round pier, Phong pulls Khánh back up to his feet. Khánh admits Long conned him, grabs the mic himself, and orders the south gate swung wide open so every BlueGem kid pours onto the sand.
- **Branch C (`cut_deal`):** Phong corners Khánh behind the stage huts before the speech; Khánh signs over the remaining cash, restores Nam's band slot on the main stage, and sheepishly hands out gold wristbands while Chi laughs her head off.
- **Shared Closer:** Fireworks bloom over the lagoon as Nam's band kicks into the graduation track and the crowd floods the beach.

### `epilogue` — "Morning Light & The Bus East"
- **Location:** Sparkle Salt Cove sunrise → quick MBP1 neighborhood vignettes → **`Bến trả MBP 2-3` VeryBus stop** beside VeryUni (`hour: 8.5`).
- **Conditional Beats:**
  1. **Graduation Polaroid Freeze-Frame:** Trang snaps Phong in his customized outfit beside his top-trust romance partner(s) (if juggling 2+, includes a 4-second comedic side-eye reaction shot before they all grin for the flash!).
  2. **Township Vignettes (3s each):** Cô Lan's spotless Very 8; Chú Hùng sipping trà đá with a subtle nod to Phong; Tú's crew wheelie-ing past VeryCommercial; Chú Tám hanging a framed newspaper clipping beside Phong's gloves.
  3. **MBP 2 & 3 Expansion Hook:** One week later at **`Bến trả MBP 2-3`**, a gleaming green VeryBus hisses to a stop. Nam jogs over waving two tickets east toward Mega Splash Park & VeryGrand World (`epilogue_ticket`). Phong smirks, checks his watch, and steps onto his scooter — *"First let's get coffee."* → Seamless return to permanent MegaBay Park 1 Free Roam.

---

## 5. Mission Success Stingers (Rule: Zero Unceremonious Endings)
Every one of the 16 main missions ends with a crisp **5–10 second in-world stinger** (3-second camera hold/orbit on the resolved prop or crew reaction + 1 punchy bilingual victory line + styled VND/Respect/Unlock reward card) before returning control smoothly.
