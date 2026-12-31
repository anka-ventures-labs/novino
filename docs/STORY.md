# Story Bible · Working Title: *Novino* (Last Bell at Ocean Park)

> **Language:** Full bilingual **English / Vietnamese** (authored side-by-side, never machine-translated).
> **Protagonist:** Player-named, male, customizable hair & wardrobe — defaults to **Phong** (18, Vinschool Ocean Park senior).
> **Setting:** **Vinhomes Ocean Park 1** (Gia Lâm, Hanoi) — Sapphire S1/S2, Vinschool, Brighton College, Hải Âu shophouses, Vincom Mega Mall, TechnoPark Tower, VinUni, Sao Biển & Ngọc Trai villas, Crystal Salt Lagoon, and the adjacent Old Village lanes. Future expansion hook: **Ocean Park 2 & 3**.
> **Tone:** Lighthearted comedy, mischievous urban freeroam, *Bully* meets *GTA* at 18 — **zero felonies, zero blood, zero blades, zero guns**. High-energy freeflow street brawls, destructible/borrowable VinFast scooters & cars, part-time hustles, classes, coffee dates, and Vinhomes Security (BQL) chases.

---

## 1. Logline

**EN:**
You just turned 18 in Vinhomes Ocean Park 1. Ten days until graduation, your parents are out of town, the rich-kid Student Council President just framed you for trashing the Vice Principal’s VF 8, and every Vinhomes security guard has your face on their walkie-talkie. Survive probation, attend class, work part-time shifts, take your crush for iced coffee by the lake, borrow a few VinFast rides, and crash the Salt Lagoon graduation party so the whole class gets in.

**VI:**
Vừa tròn 18 tuổi ở Vinhomes Ocean Park 1. Còn đúng 10 ngày nữa là Lễ Trưởng Thành, bố mẹ đi công tác xa, thằng Lớp trưởng nhà biệt thự Ngọc Trai vừa đổ vấy vụ phá xe VF 8 của cô Hiệu phó lên đầu bạn, còn mấy chú bảo vệ Vinhomes thì phát ảnh bạn khắp bộ đàm. Đi học giữ hạnh kiểm, làm thêm kiếm tiền, rủ crush ra hồ Ngọc Trai uống cà phê, "mượn tạm" vài chiếc VinFast, rồi quậy tung đêm tiệc bãi biển nước mặn để cả khối được vào chung vui.

---

## 2. Core Narrative & Tone Guardrails

1. **Mischief, never felony — full GTA freedom to brawl anywhere.**
   - **Combat is the feel-good highlight** (like Veil’s yard fights). Phong can pick a fight with **anyone, anywhere** in Ocean Park 1 — rival crews, classmates, cocky VinUni bros, ordinary adult residents, car owners, or Vinhomes Security guards — with escalating degrees of offense and comedic consequences.
   - Fights combine **Boxing, Muay Thai, and Wing Chun** (rapid chain punches, knife-hand chops, sticky-hand traps, short elbows, one-inch punches, aimed throws into bushes/benches) plus street props (baseball bat, bamboo stick/broom, brick/stone, traffic cone).
   - Knocked-out rivals sit on the curb groaning (*"Thôi thôi, tao chịu!"* / *"Alright, alright, I’m out!"*). Zero blood, zero blades, zero guns, zero deaths.
   - "Jacking" a VinFast scooter or car means pulling the driver out or hopping onto a parked ride while the owner yells and chases you down the block. Wrecking a car dents panels, shatters glass, and makes it smoke and stall (using Atum World’s `vehicles/wreck.gd` and `breaking/`).
2. **Minimal gating — let loose early.**
   - After a brisk Opening + short intro guidance missions (teaching freeflow fighting, scooters/cars, classes, a first job shift, and dodging BQL), **all of Ocean Park 1, all VinFast scooters & cars, free street fighting, jobs, shops, Chú Tám’s gym, and dating open wide**. Story Acts unlock fresh narrative setpieces, new crew hangouts, and deeper combat techniques rather than locking core sandbox freedom behind late chapters.
2. **Vinhomes Security (BQL), not cops.**
   - **1 Star:** Guard blows a whistle and jogs after you (*"Này cháu ơi, đứng lại!"*).
   - **2 Stars:** Guards pursue on electric scooters and buggies, trying to collar/tackle you.
   - **3 Stars:** Chief Hùng deploys cones/barricades on the boulevard and broadcasts over megaphone (*"Đề nghị cư dân dừng xe chấp hành nội quy!"*).
   - **Busted = Comedy, not prison:** Marched to the **BQL Security Office** or **Vinschool Detention Room**, pay a small VND fine (or finish a 20-second chalkboard/sweeping task), and walk right back out.
   - **Old Village Safe Haven:** The tight 2-metre lanes just outside OCP1’s boundary (`Làng Đa Tốn` edge) are too narrow for BQL buggies — natural cooldown turf and upgrade shack.
3. **No cartoon villains (Veil’s rule).**
   - Every antagonist has an ordinary, relatable pressure behind their act. Even the final boss can be humiliated publicly, beaten cleanly in a 1-on-1 pier fight, or negotiated into opening the gates. The town remembers what Phong chose.
4. **Nothing ends unceremoniously (Veil’s rule).**
   - Authored cinematic cutscenes anchor the **Game Opening**, **start and end of all 4 Acts**, **every mission completion** (crisp 5–12s stinger + reward card), and a **conditional Epilogue**.
5. **Dry, grounded, bilingual voice.**
   - Short lines. People talk about iced tea, parking fees, sneakers, and GPA while meaning pride, friendship, and growing up. Natural Hanoi teen cadence in VI; sharp, unstilted *Bully*-style humor in EN.

---

## 3. The Cast

### Protagonist & Inner Circle

| Character | Age / Turf | Role & Personality |
|---|---|---|
| **Phong** *(default; player-renameable, male)* | 18 · Sapphire S1.02 (24th floor) | Just turned 18. Sharp-tongued, loyal, decent boxer, allergic to rich-kid condescension. Starts with a scuffed Vinschool uniform, a modest VND allowance, and a beat-up Evo200. |
| **Nam** | 18 · Sapphire S2.10 | Best friend, bedroom producer, and school meme-page admin. His graduation band set and rented PA gear got axed by Khánh. Constantly pitches chaotic schemes that somehow work half the time. |
| **Chú Tám** | 58 · Old Village lane (outside OCP1 edge) | Former multi-discipline champion (**Boxing, Muay Thai, and Wing Chun**) now running a cramped scooter repair & paint shack down a 2m alley BQL buggies can’t enter. Teaches Phong Boxing footwork, Muay Thai knees/elbows, and iconic Wing Chun chain punches, chops, and one-inch strikes; repairs/repaints rides and keeps a sparring yard out back. |

### Antagonists (One per District)

| Character | Age / Turf | Role & Human Flip-Side |
|---|---|---|
| **Đức** | 18 · Vinschool / Sapphire courts (plus Brighton scrimmages) | Varsity basketball captain and Khánh’s hired muscle. Pulled the Day-1 foam-and-cone prank on Cô Lan’s VF 8 in exchange for VIP Lagoon passes and rare sneakers. *Flip-side:* Sick of being talked down to by villa kids; respects anyone who beats him straight up. |
| **Tú "Theon"** | 19 · Hải Âu 2 & Vincom Mega Mall | Flashy gap-year scooter tuner leading the **Hải Âu Scooter Crew** on a custom VinFast Theon S. Hired to clear Phong’s flyers off the mall plaza. *Flip-side:* Pure gearhead with a code of honor — beat him on wheels and fists and the whole crew rides for you. |
| **Anh Long** | 21 · VinUni & TechnoPark Tower | Khánh’s slick older cousin, self-styled "event founder" cruising in a leased white VF 9. Actually pocketed the 68M VND Senior Class Fund to plug his failed startup/event debts while flexing on Vinschool seniors. |
| **Khánh** | 18 · Ngọc Trai detached villa | Student Council President. Spotless blazer, immaculate hair, father sits on the residents' committee. Turned Graduation Night into an invite-only VIP party to hide the missing class fund. *Flip-side:* Long conned him into "investing" the fund; Khánh is terrified of his father finding out he got played. |

### Authority Figures

| Character | Turf | Role |
|---|---|---|
| **Cô Lan** | Vinschool Ocean Park | Vice Principal. Sharp, fair, drives a deep-blue VF 8. Places Phong on 10-day graduation probation (must attend core classes + pay back detailing damages), though she quietly suspects Khánh isn’t as spotless as his tie. |
| **Chú Hùng** | Vinhomes Security (BQL) | Chief of Security. Walkie-talkie on shoulder, lead electric buggy, polite residential announcements even mid-chase. Exasperated by Phong, yet warms up if Phong helps him handle off-duty headaches on side errands. |

### The Four Romance Arcs (All 18 · Same-Age Peers)

Each character has a daily OCP1 schedule, 4 trust stages (modeled on Veil’s `regard.gd`), coffee/street-food/sunset dates, small gifts, and comedic *Bully*-style jealousy scenes if Phong flirts with two of them on the same street.

| Character | Turf & Identity | Dynamic with Phong | Signature Date Spots |
|---|---|---|---|
| **Linh** | 18 · Sapphire S1.02 neighbor, Class Vice-Rep | Sharp-tongued overachiever who pretends to scold Phong about his conduct score while secretly texting him BQL patrol gaps. | Iced coffee under S1 shophouses, sunset walk along Ngọc Trai lake, Vinschool quiet bench. |
| **My** | 18 · Vinschool senior, part-time barista & acoustic guitarist at Hải Âu 2 | Deadpan, independent, hates fake influencers. Works the afternoon shift where Phong gets his first job. | Late-night café closing shift, riding double on an Evo200 along Hải Âu 2, Vincom mall snacks. |
| **Chi** | 18 · Ngọc Trai villa, Khánh’s rebellious twin sister | Despises her brother’s VIP pretensions; keeps a dented aluminum bat in the villa shed and loves controlled chaos. | Smashing junk crates behind Sao Biển, sneaking onto the Crystal Lagoon pier at dusk, bún chả in the Old Village. |
| **Trang** | 18 · Brighton / Vinschool joint photo club lead | Fearless golden-hour chaser always climbing for the cleanest skyline frame of TechnoPark and the Lagoon. | TechnoPark fountain at blue hour, VinUni colonnade lawn, Salt Lagoon palm huts at 17:00. |

---

## 4. The Four-Act Dramatic Arc (~16–18 Main Missions)

### Opening Cutscene · *"Happy 18th, Don’t Mess Up"* (`open_eighteen`)
- **Location:** Sapphire S1.02 balcony → lobby → Vinschool drop-off loop (07:20, clear Hanoi morning).
- **Directed beats:**
  1. Quick montage: Phong blows out a single crooked candle on a convenience-store cupcake in his S1.02 apartment; a sticky note from Mom & Dad sits on the fridge beside a modest stack of 500k VND bills (*"Con lớn rồi, giữ hạnh kiểm tốt đến lễ trưởng thành nhé."*).
  2. Down in the S1 plaza, Phong hops on his scuffed Evo200 (player gets a 30-second playable ride to Vinschool while Nam babbles from the pillion seat about their banned graduation band set).
  3. **The Setup:** As Phong pulls up beside Cô Lan’s parked VF 8 at the Vinschool gate, a bucket of pink party foam + traffic cones drops off the overhang onto the bonnet — triggered remotely from across the street. Before Phong can blink, Khánh steps up recording on his phone, Đức points, and **Chú Hùng** rolls up in a BQL buggy blowing his whistle.
  4. Smash cut to Cô Lan’s office: **Vinschool Probation Slip** stamped on screen. Ten days to graduation. Title card drops over an aerial sweep of Ocean Park 1.

---

### Act I · *Probation & Petty Justice* (Sapphire S1/S2 & Vinschool · 4 Missions)
- **Act I Opening Cutscene (`act1_start`):** Phong walks out of Vinschool detention with a yellow probation slip; Linh catches him at the gate and quietly hands him a torn **BQL Gate-Cam Receipt** showing Đức carrying pink foam canisters past S1.02 at 06:55.
- **Dramatic Arc:**
  - Phong attends his first mandatory class (PE / Boxing or Civic Ed) and works his first part-time shift at **My’s Hải Âu café** to pay the first installment of Cô Lan’s detailing fine.
  - Phong and Nam hunt down the prefects and Brighton-crossover ringers covering for Đức, learning the ropes of freeflow fighting, street props (broom/brick), and ducking 1-star BQL patrols down the Old Village lane (meeting **Chú Tám**).
  - Confronting Đức reveals the foam prank wasn’t just petty — Khánh paid him out of the **missing Senior Class Fund** to keep Nam and the Sapphire kids out of the Lagoon party.
- **Act I Finale & Boss (`act1_end`):**
  - **Setpiece:** Late-afternoon freeflow brawl at the **Sapphire Sports Court** against Đức and four varsity/Brighton ringers, followed by a chaotic scooter dodge past Chú Hùng’s arriving BQL buggies.
  - **Resolution:** Đức sits dazed against the chain-link fence and hands over a crumpled **VIP Lagoon Flyer** stamped with *"Hải Âu Scooter Crew — Official Promo."*
  - **Unlocks:** Full part-time job board, Chú Tám’s **Muay Thai & Wing Chun** training sessions (Boxing fundamentals open immediately after intro), romance arcs with **Linh** and **My**.

---

### Act II · *Cash, Chaos & Scooters* (Hải Âu Shophouses & Vincom Mega Mall · 4–5 Missions)
- **Act II Opening Cutscene (`act2_start`):** Dusk outside **Vincom Mega Mall**. Tú "Theon" and his crew roll up in formation on neon-lit VinFast scooters, ripping down Nam’s homemade *"Everyone’s Invited"* graduation posters and laughing at Phong’s stock Evo200.
- **Dramatic Arc:**
  - To fund a rival graduation bash and win the street, Phong hustles courier/barista shifts, upgrades his ride at Chú Tám’s shack, and trades escalating pranks with the Hải Âu Scooter Crew.
  - Mischief setpieces: swapping the mall plaza’s VIP promo banners while dodging 2-star BQL scooter guards; smashing Tú’s pretentious parked show-scooters with a baseball bat during a live-streamed flex; "borrowing" a showroom **VF 7** (or hijacking a **VinBus** loop) to outrun a BQL perimeter around Hải Âu 2.
  - **Chi** (Khánh’s twin sister) shows up mid-act on the back of a scooter with a baseball bat of her own, tipping Phong off that the real money didn’t stay with Tú — it went to their cousin **Anh Long** at **TechnoPark**.
- **Act II Finale & Boss (`act2_end`):**
  - **Setpiece:** **Midnight Hải Âu 2 Scooter Rally** → high-speed street race past the lit shophouses straight into a **Vincom Forecourt Brawl** against Tú "Theon" and his crew (freeflow + bats/cones).
  - **Resolution:** Tú laughs, wipes his cheek, and tosses Phong the keys to a tuned ride — the Hải Âu Scooter Crew flips to Phong’s side. Cutscene shows Tú pointing across the lake toward the glowing spire of **TechnoPark Tower**.
  - **Unlocks:** Custom paint/stickers & tuned rides at Chú Tám’s garage, Hải Âu Scooter Crew as freeroam allies, romance arc with **Chi**. *(Note: borrowing/jacking and wrecking any VinFast scooter or car is already unlocked from Day 1 after the brief intro!)*

---

### Act III · *The Flex & The Receipt* (TechnoPark & VinUni · 4–5 Missions)
- **Act III Opening Cutscene (`act3_start`):** Afternoon at **VinUni’s gothic colonnade**. Anh Long leans against his leased white **VF 9**, bragging to a crowd (and trying to charm **Trang**, who is visibly rolling her eyes behind her camera) about his "exclusive Ocean Park Beach Gala" funded by "angel sponsors."
- **Dramatic Arc:**
  - Trang teams up with Phong after Long tries to confiscate her memory card for catching him arguing with Khánh over unpaid bills.
  - Classic heist comedy: Phong borrows an intern/courier vest (Veil’s disguise system) to sneak past **TechnoPark** lobby security, dodges cameras and nosy office guards, and plants Nam’s meme reel on Long’s pitch deck.
  - When Long bolts in his white **VF 9**, Phong chases him around **Ngọc Trai Lake** in a borrowed car/scooter while tossing bricks/traffic cones and dodging a **3-star BQL megaphone lockdown**.
- **Act III Finale & Boss (`act3_end`):**
  - **Setpiece:** **TechnoPark Fountain Showdown** at night with the giant LED star burning red and gold on the tower behind them. Freeflow brawl against Long’s gym-bro entourage + wrecking Long’s leased VF 9 until he pops the trunk and surrenders the folder.
  - **Resolution:** Phong pulls out the **Signed Class Fund Transfer & Event Invoice** — proving Long bled the 68M VND dry and left Khánh holding the bag. Cutscene cuts to **Ngọc Trai Island** where Khánh watches the leak hit the school group chat and orders the villa & lagoon gates locked down early.
  - **Unlocks:** Final combat tier from Chú Tám, upscale evening date spots (TechnoPark blue-hour coffee, VinUni lawn), romance arc with **Trang**.

---

### Act IV · *Crash the Lagoon* (Ngọc Trai / Sao Biển Villas & Crystal Salt Lagoon · 4 Missions)
- **Act IV Opening Cutscene (`act4_start`):** Graduation Eve at **Chú Tám’s Old Village shack**. Nam, Linh, My, Chi, Trang, Đức (if won over), and Tú’s Scooter Crew gather around Phong’s customized ride under a single warm bulb. Tomorrow night is Graduation at the Salt Lagoon — and Khánh has paid for double BQL patrols at every Ngọc Trai bridge.
- **Dramatic Arc:**
  - Prep missions: snagging VIP wristbands from the **Sao Biển** print shop, recruiting/distracting **Chú Hùng** (if Phong completed his side favors, Hùng conveniently schedules a "mandatory tea break" at the south gate!), and escorting Nam’s PA speakers in an **EC Van / VinBus** through a hilarious 3-star BQL barricade gauntlet across the villa avenues.
  - Driving straight through the **Ngọc Trai** villa streets onto the **Crystal Salt Lagoon** boardwalk as the sun sets over the white sand and palm huts.
- **Act IV Finale & Boss (`act4_end`):**
  - **Setpiece:** **Crystal Salt Lagoon Finale** under string lights, palm huts, and fireworks. Multi-wave freeflow brawl across the sand and wooden loungers against Khánh’s villa clique — culminating on the **round pier** in a 1-on-1 showdown with Khánh.
  - **Three Veil-Style Endings to the Climax:**
    1. **Broadcast the Receipts (Public Comedy):** Plug Nam’s laptop into the beach projector mid-speech — the entire class laughs Khánh off the stage, and Cô Lan tears up Phong’s probation slip on the spot.
    2. **Clean Pier Fight (Respect):** Beat Khánh fair and square on the round pier without humiliating him in front of his dad; Khánh admits Long scammed him, opens the gates himself, and pays back the band’s gear out of pocket.
    3. **Cut a Deal (Smooth Operator):** Corner Khánh before the speech and force him to refund the class fund and co-host an open-gate beach bash — chaotic peace, maximum VND payout.

---

### Epilogue Cutscene · *"Last Bell & The Bus East"* (`epilogue`)
- **Location:** Crystal Salt Lagoon beach → Sapphire S1.02 sunrise → **`Bến trả OCP 2-3` VinBus stop** beside VinUni.
- **Conditional beats (just like Veil):**
  - **Graduation photo freeze-frame** on the white sand showing Phong in his customized outfit with **whichever romance partner(s)** reached top trust (or hilarious side-eye banter if he juggled more than one!).
  - **Neighborhood scorecard:** Quick visual vignettes of what changed (Cô Lan’s restored VF 8, Chú Hùng sipping trà đá with a faint grin, Tú’s crew doing wheelies down Hải Âu, Chú Tám hanging Phong’s framed boxing gloves in the village shack).
  - **Expansion Teaser:** A week after graduation, Nam rolls up on a scooter pointing at an electric **VinBus** pulling into **`Bến trả OCP 2-3`**, holding two tickets for a summer gig out east. Fade out → **Free Roam unlocked forever** with all jobs, dates, vehicles, and mischief open.

---

## 5. Inspectable Game Artifacts (Using Veil’s Visual Artifact Reader)

Every key story beat is backed by a tangible, bilingual inspectable artifact (no walls of text — real props with visual layout):

| Act | Artifact (EN / VI) | What It Shows |
|---|---|---|
| Intro | **Vinschool Probation Notice / Giấy Nhắc Nhở Hạnh Kiểm** | Cô Lan’s stamp, 10-day countdown, detailing fine amount, and required classes. |
| I | **BQL Gate-Cam Printout / Ảnh Camera Cổng S1** | Timestamped 06:55 still of Đức hauling pink foam buckets past S1.02. |
| I | **VIP Lagoon Flyer / Vé Mời Tiệc Biển VIP** | Glossy gold-on-navy card with Hải Âu Scooter Crew stamped on the back. |
| II | **Old Village Garage Receipt / Phiếu Sửa Xe Chú Tám** | Hand-scribbled parts list + map doodle showing BQL blind alleys. |
| II | **Class Group Chat Screenshot / Ảnh Chụp Nhóm Lớp 12A1** | Leaked messages showing the 68M VND fund transfer to "Anh Long Events." |
| III | **TechnoPark Visitor Badge / Thẻ Khách TechnoPark** | Borrowed courier pass used to sneak past the lobby desk. |
| III | **Signed Event Invoice / Hóa Đơn Đặt Cọc Tiệc Biển** | The smoking gun: Long’s signature, fake vendor fees, and Khánh’s panicked margin note. |
| IV | **Lagoon VIP Wristband / Vòng Tay Biển Hồ** | Neon wristband needed (or forged) to slip the band gear past Ngọc Trai gates. |
| Epilogue | **Graduation Photo & OCP 2–3 Bus Ticket / Ảnh Kỷ Yếu & Vé Xe OCP 2–3** | Snapshot of Phong + crew/romance + summer teaser east across the ring road. |

---

## 6. Bilingual Voice Samples (EN & VI Side-by-Side)

### Sample A — Opening Gate Incident (Phong, Nam & Chú Hùng)
- **Nam:**
  - *EN:* "Relax, bro. Nobody checks the drop-off lane at 7:20. By fifth period we’ll be legends."
  - *VI:* "Yên tâm đi ông ơi. 7 giờ 20 ai soi làn trả khách đâu. Hết tiết năm là cả trường nể ngay."
- *(Pink foam splashes across Cô Lan’s VF 8. A whistle shrieks.)*
- **Chú Hùng (over walkie-talkie):**
  - *EN:* "Unit Four, hold the north gate! Boy from S1.02 just painted the Vice Principal’s VF 8 like a birthday cake. Repeat: stop the boy, watch the flowerbeds!"
  - *VI:* "Tổ 4 chốt cổng Bắc ngay! Thằng bé tòa S1.02 vừa phủ bọt hồng kín xe VF 8 cô Hiệu phó như bánh sinh nhật rồi. Nhắc lại: chặn nó lại, đừng giẫm bồn hoa!"
- **Phong:**
  - *EN:* "Happy eighteenth to me."
  - *VI:* "Chúc mừng sinh nhật tuổi mười tám rực rỡ luôn."

### Sample B — Flirting at S1 Shophouses (Linh & Phong)
- **Linh:**
  - *EN:* "Two days on probation and you already owe the BQL half a million. Are you speed-running expulsion?"
  - *VI:* "Mới treo hạnh kiểm được hai hôm mà đã nợ Ban Quản Lý nửa củ. Ông tính phá kỷ lục bị đuổi học à?"
- **Phong:**
  - *EN:* "Depends. If I buy you a peach tea right now, do you suddenly remember when Chú Hùng’s shift changes?"
  - *VI:* "Còn tùy. Giờ tôi mời bà cốc trà đào cam sả, tự dưng bà có nhớ mấy giờ chú Hùng đổi ca không?"
- **Linh:**
  - *EN:* "Less ice, half sugar. And the south gate goes quiet at 16:30. Don’t tell anyone I’m cheap."
  - *VI:* "Ít đá, năm mươi đường. Cổng Nam vắng lúc 4 rưỡi chiều. Cấm nói với ai là tôi dễ mua chuộc đấy."

### Sample C — 2-Star Vinhomes Security Chase Barks
- **Guard on Buggy:**
  - *EN:* "Hey! Slow that Evo down! This is a residential boulevard, not a racetrack!"
  - *VI:* "Này cháu ơi! Đi chậm con Evo lại! Đường nội khu chứ có phải trường đua đâu!"
- **Rival Knocked Out on Curb:**
  - *EN:* "Okay, okay, quit swinging! My mom just bought me this shirt!"
  - *VI:* "Thôi thôi đừng đấm nữa! Áo này mẹ tao mới mua hôm qua!"

---

## 7. Ownership Split (Project Standing Rule)

- **Writing, Story, Cutscene Scripts, Bilingual EN/VI Strings & Artifacts:** Antigravity Gemini Neon.
- **Visuals, Mechanics Wiring & World Building:** Claude Opus & Codex Astra (with batched single-pass cross-family checkpoint review-and-fix per the T3 Code Playbook).
- **Foundation Reuse Rule:** Build directly on **Atum World** (`addons/anka_world`) and **Hanoi (`origin/feat/ocean-park`)**; extract any reusable systems from **Veil** (freeflow combat, `regard.gd` romance, `cinema.gd` cutscenes, visual artifact reader, `story.gd`/`missions.gd`, `watch/` heat) cleanly into Atum World per `AGENTS.md` rather than duplicating code.

## Texts that must be seen

`python3 tests/check_texts.py` lists every text of `story/` that no code or
data shows. `check_story.py` runs it, and so does CI. `--all` prints what
shows each text. A text that has no place in the game stands in `ALLOWED`
with the reason. A new text needs code that shows it, or a reason there.
The check reads code, it does not play: whether a text appears at the right
moment still has to be tried.
