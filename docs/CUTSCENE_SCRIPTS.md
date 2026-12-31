# Novino · Locked Cutscene Scripts & Story Anchors (EN / VI)

> **Status:** Locked Story-Anchor Screenplay v1 (runtime-bound to `story/cutscenes.json`, `story/dialogues_act1.json`, `story/dialogues_acts2_to_4.json`, and Atum World's `staging/cinema.gd`).
> **Purpose:** Every major story turn lives in a short, punchy, skippable cutscene anchored to a real Ocean Park 1 location (`game/data/novino/anchors.json`). A player who watches only these 12 story anchors (+ 2 comedic busted gags) understands 100% of the plot from Phong's 18th birthday to the Ocean Park 2 & 3 bus stop.
> **Protagonist placeholder:** `{player}` defaults to **Phong** (customizable male senior, live outfit/hair preserved in every shot).

---

## Story Spine at a Glance (12 Main Anchors + 2 Busted Gags)

| # | Cutscene ID | Trigger | Ocean Park 1 Anchor | What Unfolds for the Player |
|---|---|---|---|---|
| 0 | `open_eighteen` | Game start (`m0_eighteen`) | `sapphire_s1` → `sapphire_s1_plaza` → `vinschool_gate` → `vinschool_yard` (07:20) | Phong turns 18; 68M class fund locked behind VIP passes; Khánh & Đức frame Phong with pink foam on Cô Lan's VF 8; 10-day probation & 500k detailing fine stamped. |
| 1 | `act1_start` | Act I open (`m1_first_bell`) | `vinschool_gate` (11:24) | Linh slips Phong the 06:55 S1 gate-cam printout pinning Đức in orange sneakers; sets up PE, café cash, and dodging BQL. |
| 2 | `act1_end` | Act I end (`m4_court_rules`) | `sapphire_court` (16:48) | Beaten Đức confesses Khánh paid him out of the class fund and drops the gold VIP Lagoon Flyer stamped **Hải Âu Scooter Crew**; Chú Hùng's buggy arrives as Nam pulls Phong toward Vincom. |
| 3 | `act2_start` | Act II open (`m5_banner_swap`) | `vincom_plaza` (18:12) | Tú "Theon" and 6 tuned riders tear down Nam's posters at Vincom Mega Mall on Khánh's payroll and mock Phong's Evo200. |
| 4 | `act2_end` | Act II end (`m8_midnight_haiau`) | `vincom_plaza` (21:30, night) | After the race & Wing Chun brawl, Tú laughs, tosses spare keys, and flips Hải Âu to Phong's side; Chi & Tú point across the lake to **Anh Long** at **TechnoPark Tower**. |
| 5 | `act3_start` | Act III open (`m9_vinuni_bluff`) | `vinuni_arches` (14:30) | Anh Long tries to snatch Trang's 50mm camera under VinUni's arches; Phong calls out the 68M class fund paying Long's leased white VF 9. |
| 6 | `act3_end` | Act III end (`m12_under_the_star`) | `technopark_fountain` → `ngoc_trai_villa` (20:24, night) | Long's VF 9 stalls in white radiator steam; Phong grabs the **Signed 68M Invoice** (incl. 25M pink foam); Nam blasts it to 12A1 chat → cut to Khánh panicking at Ngọc Trai and locking down the Lagoon bridges. |
| 7 | `act4_start` | Act IV open (`m13_rally_crews`) | `old_village_shack` (19:00, night) | War council in Chú Tám's 2 m alley: Chú Tám wraps Phong's hands while Nam, Tú, and Chi lock in the Graduation Night plan and frame the 3 finale choices. |
| 8A | `act4_end_broadcast` | Act IV Finale A (`m16_last_bell_pier`) | `lagoon_pier` (19:48, night) | Nam plugs HDMI into the 10 m stage screen; Cô Lan reads the foam receipt and shreds Phong's probation slip; Khánh throws open the south gate. |
| 8B | `act4_end_pier_clean` | Act IV Finale B (`m16_last_bell_pier`) | `lagoon_pier` (19:48, night) | Phong beats Khánh clean 1-on-1 without exposing him to his dad; Khánh opens the south gate himself and repays Nam's speakers. |
| 8C | `act4_end_deal` | Act IV Finale C (`m16_last_bell_pier`) | `lagoon_palm_huts` (19:48, night) | Backstage deal: Khánh transfers the remaining budget and hands Nam the main stage keys; Chi steps out laughing; gates swing open. |
| 9 | `epilogue` | Post-Act IV (`m16_last_bell_pier`) | `lagoon_beach` → `old_village_shack` → `ocp23_bus_stop` (08:30) | Conditional Graduation Polaroid (6 romance/solo variants) → OCP1 vignettes (Cô Lan, Chú Hùng, Chú Tám) → Nam waves two VinBus tickets at **Bến trả OCP 2-3** before permanent Free Roam. |
| R1 | `busted_bql` | Caught by BQL on roads | `sapphire_s1_plaza` (13:00) | Chú Hùng pours iced tea, issues a capped VND residential fine (`{fine}`), hands back Phong's helmet, and shoos him back out. |
| R2 | `busted_school` | Caught on Vinschool campus | `vinschool_yard` (15:00) | Cô Lan oversees Phong wiping the whiteboard clean and sends him right back to his afternoon. |

---

## 0. `open_eighteen` — "Happy 18th, Don't Mess Up"
**Anchors:** `sapphire_s1` → `sapphire_s1_plaza` → `vinschool_gate` → `vinschool_yard` · **07:20 Morning**

- **Shot 1 (`birthday_cupcake`, close-up `fov: 28`):** Convenience-store cupcake with a crooked `18` candle; sticky note over two 500k VND bills on the fridge.
  - **Phong (EN):** "Eighteen today. One crooked convenience-store cupcake, two crisp 500k bills on the fridge, and a sticky note from Mom: 'Keep your conduct clean till graduation.' Easy enough."
  - **Phong (VI):** "Hôm nay tròn mười tám. Một cái bánh cupcake cửa hàng tiện lợi cắm nến hơi xiêu, hai tờ năm trăm nghìn kẹp trên tủ lạnh, kèm giấy nhớ của mẹ: 'Giữ hạnh kiểm tốt tới Lễ Trưởng Thành nhé con.' Quá đơn giản."
- **Shot 2 (`plaza_evo_handoff`, dolly `fov: 38`):** S1.02 plaza; Phong hops on his scuffed Evo200 as Nam jogs up carrying a mic stand and climbs onto the pillion seat. *(Seamless playable Evo200 ride to Vinschool gate follows in gameplay.)*
  - **Nam (EN):** "Happy birthday, {player}! Hop on the Evo — Khánh just cut our band from the Salt Lagoon graduation party and turned the whole beach VIP-only!"
  - **Nam (VI):** "Chúc mừng sinh nhật, {player}! Lên con Evo nhanh — thằng Khánh vừa gạch tên ban nhạc tụi mình khỏi tiệc tốt nghiệp Biển Hồ rồi biến cả bãi cát thành khu VIP riêng!"
  - **Phong (EN):** "Wait — we paid 68 million into the 12A1 class fund so the whole grade could go. What do you mean VIP-only?"
  - **Phong (VI):** "Khoan — cả khối góp 68 triệu tiền quỹ lớp 12A1 để mọi người cùng đi mà. VIP riêng là sao?"
  - **Nam (EN):** "Relax, bro. We'll post our flyers at Vinschool before first bell. Nobody checks the drop-off lane at 7:20 — park right next to that shiny blue VF 8."
  - **Nam (VI):** "Yên tâm đi bạn. Mình dán tờ rơi ở Vinschool trước trống vào lớp. 7 giờ 20 ai soi làn trả khách đâu — đỗ sát con VF 8 xanh bóng loáng kia kìa."
- **Shot 3 (`vf8_foam_trap`, `fov: 36` + macro insert `fov: 24` on fishing line snapping):** Pink party foam and four cones cascade onto Cô Lan's VF 8. Khánh films, Đức grins in orange high-tops, Chú Hùng rolls in blowing his whistle.
  - **Phong (EN):** "Nam, that's Vice Principal Lan's car— wait, what's that fishing line on the canopy?!"
  - **Phong (VI):** "Nam ơi, xe cô Hiệu phó Lan đấy— khoan, sợi dây cước gì treo trên mái hiên kia?!"
  - **Khánh (EN):** "Oh — caught in 4K! Everybody look what {player} just dumped on Vice Principal Lan's car! Twelve cans of pink party foam!"
  - **Khánh (VI):** "Ồ — quay nét 4K luôn nhé! Cả trường ra xem {player} vừa đổ cái gì lên xe cô Hiệu phó Lan này! Mười hai bình bọt tiệc màu hồng luôn!"
  - **Đức (EN):** "Pink foam and four traffic cones? Bold eighteenth-birthday move, Sapphire boy."
  - **Đức (VI):** "Bọt hồng với bốn cái cọc tiêu? Quà sinh nhật tuổi mười tám chơi lớn phết đấy ông em chung cư."
  - **Chú Hùng (EN):** "Unit Four, hold the north gate! Kid from S1.02 just turned the Vice Principal's VF 8 into a birthday cake! Watch the flowerbeds!"
  - **Chú Hùng (VI):** "Tổ 4 chốt cổng Bắc ngay! Cậu bên tòa S1.02 vừa biến xe VF 8 cô Hiệu phó thành bánh sinh nhật rồi! Cẩn thận đừng giẫm bồn hoa!"
- **Shot 4 (`probation_stamp_title`, `fov: 30`):** Red rubber stamp hits the Vinschool Probation Notice → **Title Card: NOVINO · LAST BELL AT OCEAN PARK**.
  - **Cô Lan (EN):** "Ten days until graduation, {player}. Three core classes, five hundred thousand VND for detailing, and zero more BQL slips — or you sit out the ceremony. Dismissed."
  - **Cô Lan (VI):** "Còn đúng mười ngày nữa là Lễ Trưởng Thành, {player}. Đủ ba tiết chính khóa, bồi hoàn năm trăm nghìn tiền rửa xe, và không thêm biên bản BQL nào nữa — không thì ở nhà khỏi dự lễ. Về chỗ."
  - **Phong (EN):** "Ten days, half a million in the hole, framed on camera... happy eighteenth to me."
  - **Phong (VI):** "Mười ngày, âm nửa triệu, bị gài bẫy trước ống kính... chúc mừng sinh nhật tuổi mười tám rực rỡ luôn."

---

## 1. `act1_start` — "The Tear in the Story"
**Anchor:** `vinschool_gate` · **11:24 Midday**

- **Shot 1 (`gate_two_shot`, `fov: 30`):** Phong exits folding the probation notice; Linh leans against the pillar.
  - **Linh (EN/VI):** "You lasted exactly eighteen minutes into adulthood before getting stamped in red ink. New Vinschool record." / "Ông vừa bước sang tuổi trưởng thành được đúng mười tám phút đã ăn ngay dấu đỏ. Kỷ lục mới của Vinschool luôn."
  - **Phong (EN/VI):** "I didn't touch Cô Lan's car, Linh. Someone rigged a fishing line over the drop-off lane and Khánh happened to be filming." / "Tôi có đụng vào xe cô Lan đâu, Linh. Có đứa gài dây cước trên mái hiên rồi thằng Khánh đứng sẵn quay phim."
  - **Linh (EN/VI):** "I know. Which is why I borrowed the S1 north-gate thermal printout from the security desk while Chú Hùng was yelling into his radio." / "Tôi biết. Nên tôi mới tranh thủ mượn tờ ảnh camera cổng Bắc S1 ở bàn bảo vệ lúc chú Hùng đang gào vào bộ đàm."
- **Shot 2 (`cctv_slip_insert`, macro insert `fov: 22` on 06:55 CCTV slip + orange high-tops):**
  - **Linh (EN/VI):** "06:55. Twelve cans of pink foam. Bright orange high-tops. Ring any bells?" / "6 giờ 55. Mười hai bình bọt hồng. Giày cổ cao màu cam chói. Nghe quen không?"
  - **Phong (EN/VI):** "Đức — the varsity basketball captain. Wait, Đức doesn't drop twenty-five million on foam for fun. Someone paid him." / "Thằng Đức — đội trưởng bóng rổ. Khoan, thằng Đức không bỏ tiền mua chục bình bọt cho vui đâu. Có người thuê nó."
  - **Linh (EN/VI):** "Start with PE so Cô Lan doesn't tear your conduct sheet in half, earn the detailing cash, and stay off BQL's radar. I'll text you patrol gaps." / "Lo vào học tiết Thể dục trước kẻo cô Lan xé sổ hạnh kiểm, kiếm tiền trả phí rửa xe, rồi né tổ bảo vệ ra. Có khe tuần tra tôi nhắn cho."
  - **Phong (EN/VI):** "You're a lifesaver, Vice-Rep. Let me buy you iced tea after fifth period." / "Đúng là cứu tinh, lớp phó ơi. Tan tiết năm tôi mời bà trà sữa."
  - **Linh (EN/VI):** "Peach tea, half sugar, less ice. And don't make me bail you out twice." / "Trà đào cam sả, năm mươi đường, ít đá. Đừng để tôi phải cứu bồ lần hai đấy."

---

## 2. `act1_end` — "Court Rules"
**Anchor:** `sapphire_court` · **16:48 Golden Hour**

- **Shot 1 (`duc_confession`, low-angle `fov: 34`):** Đức sits propped against the chain-link fence catching his breath.
  - **Đức (EN/VI):** "Ugh... okay, okay, stop! I'm tapping out! Where the hell did you learn that combo?!" / "Ui... thôi, thôi dừng lại! Tao chịu thua! Mày học bài đánh đó ở đâu ra thế?!"
  - **Phong (EN/VI):** "Old Village alley. Now talk, Đức — who paid for the foam prank, and where did the 68 million class fund go?" / "Ngõ làng cũ. Nói mau Đức — ai chi tiền vụ xịt bọt, còn 68 triệu tiền quỹ lớp 12A1 đi đâu rồi?"
  - **Đức (EN/VI):** "Khánh paid me cash straight out of the graduation envelope! Told me to get you suspended so your Sapphire crew couldn't crash the Salt Lagoon VIP night!" / "Thằng Khánh rút tiền mặt từ phong bì quỹ tốt nghiệp trả tao! Nó bảo làm mày bị đình chỉ để hội chung cư Sapphire khỏi phá đêm tiệc VIP Biển Hồ!"
- **Shot 2 (`purple_stamp_and_buggy`, insert `fov: 22` on VIP Lagoon Flyer + whip-pan to Chú Hùng's buggy):**
  - **Phong (EN/VI):** "What's this gold flyer that fell out of your jacket? 'Hải Âu Scooter Crew — Official Promo'?" / "Tờ rơi ánh vàng rơi từ áo mày là gì đây? 'Hội Xe Điện Hải Âu — Đơn Vị Quảng Bá Chính Thức'?"
  - **Đức (EN/VI):** "Tú 'Theon' outside Vincom Mega Mall! Khánh hired his whole scooter crew to lock down the mall flyers and hype the beach party. Take it — just don't hit me again!" / "Thằng Tú 'Theon' ngoài Vincom Mega Mall! Khánh thuê cả hội xe điện của nó gom hết tờ rơi sảnh trung tâm rồi đẩy sóng tiệc biển. Cầm lấy đi — đừng đấm tao nữa!"
  - **Nam (EN/VI):** "{player}, heads up! Chú Hùng's buggy just rounded Sapphire Boulevard — grab the Evo, we're heading for Vincom!" / "{player} ơi, chạy nhanh! Xe điện chú Hùng vừa cua vào đại lộ Sapphire — nhảy lên con Evo, mình thẳng tiến Vincom!"

---

## 3. `act2_start` — "Turf at Vincom"
**Anchor:** `vincom_plaza` · **18:12 Dusk**

- **Shot 1 (`scooter_crescent_roll`, bumper-height dolly `fov: 40`):** Six tuned scooters sweep headlights across Nam's posters; Tú peels one off and tosses it onto Phong's handlebars.
  - **Tú (EN/VI):** "Cute posters, Sapphire kid. Tape them on your own elevator — Vincom Mega Mall forecourt belongs to the Hải Âu Scooter Crew." / "Áp phích dễ thương phết đấy ông em chung cư. Dán trong thang máy nhà em đi — sảnh Vincom Mega Mall là địa bàn Hội Xe Điện Hải Âu."
  - **Nam (EN/VI):** "Hey! Those cost me three hours in Canva and sixty thousand at the print shop!" / "Ơ kìa! Tốn ba tiếng thiết kế Canva với sáu chục nghìn tiền in của tôi đấy!"
  - **Phong (EN/VI):** "Nice matte-black Theon S, Tú. Bought with our 12A1 graduation fund from Khánh, or did you actually win a street race for it?" / "Con Theon S đen nhám đẹp đấy Tú. Mua bằng tiền quỹ lớp 12A1 của thằng Khánh, hay anh tự đua thắng mà có?"
- **Shot 2 (`visor_flip_challenge`, `fov: 30`):** Tú flips up his helmet visor.
  - **Tú (EN/VI):** "Watch the mouth, birthday boy. Khánh paid us to run hype for the Salt Lagoon VIP night and keep noisy high-schoolers off this plaza." / "Giữ cái mồm đấy, cậu nhóc sinh nhật. Khánh thuê bọn anh chạy truyền thông tiệc VIP Biển Hồ và dọn sạch đám học sinh ồn ào khỏi sảnh này."
  - **Phong (EN/VI):** "Then tell Khánh his hype crew is about to have a very bad week." / "Vậy nhắn Khánh là đội chạy truyền thông của nó sắp có một tuần mệt nghỉ rồi đấy."
  - **Tú (EN/VI):** "Big talk from a kid on a stock Evo200. Touch my plaza again and we'll see who walks home." / "To mồm phết cho một ông chạy con Evo200 nguyên bản. Động vào sảnh này thêm lần nữa xem ai phải đi bộ về."

---

## 4. `act2_end` — "Hải Âu Rides With Us"
**Anchor:** `vincom_plaza` · **21:30 Night**

- **Shot 1 (`keys_and_fistbump`, `fov: 32`):** Tú sits on his scooter seat laughing and tosses Phong spare keys & a crew decal.
  - **Tú (EN/VI):** "Hahaha—ow, my jaw! Alright, alright, kid! First you beat my Theon down Hải Âu 2, then you drop five of my guys with Wing Chun elbows!" / "Hahaha—ui đau quai hàm quá! Thôi chịu rồi ông em! Đã đua thắng con Theon dọc Hải Âu 2, giờ còn hạ năm anh em bằng chỏ Vịnh Xuân!"
  - **Phong (EN/VI):** "Still riding for Khánh, or do we call it even?" / "Vẫn chạy việc cho thằng Khánh nữa không, hay tụi mình chốt hòa?"
  - **Tú (EN/VI):** "Forget Khánh — guy only paid half our fee and stalled the rest. Catch these spare keys and a crew decal. From tonight, Hải Âu rides with you." / "Quên thằng Khánh đi — mới trả nửa tiền công mà còn khất lên khất xuống. Bắt lấy chìa khóa phụ với tem hội đi. Từ tối nay hội Hải Âu theo phe em."
- **Shot 2 (`technopark_skyline_push`, slow telephoto push `fov: 26` across Ngọc Trai Lake):** Chi spins her dented aluminum bat as they frame TechnoPark Tower glowing in the distance.
  - **Chi (EN/VI):** "Told you the real class fund never stayed at Vincom. Look across the lake — TechnoPark Tower." / "Đã bảo tiền quỹ lớp thật có ở lại Vincom đâu. Nhìn sang bên kia hồ kìa — tòa TechnoPark."
  - **Tú (EN/VI):** "Yeah, Khánh's smooth-talking VinUni cousin, Anh Long. Drives a leased white VF 9, calls himself an 'event founder,' and bragged he's sitting on all sixty-eight million." / "Chuẩn luôn, ông anh họ VinUni mồm mép của nó — anh Long. Chạy con VF 9 trắng đi thuê, tự xưng 'nhà sáng lập sự kiện', khoe đang ôm trọn 68 triệu."
  - **Phong (EN/VI):** "Time to pay TechnoPark and VinUni a visit." / "Tới lúc ghé thăm TechnoPark với VinUni rồi."

---

## 5. `act3_start` — "The Angel Sponsor"
**Anchor:** `vinuni_arches` · **14:30 Afternoon**

- **Shot 1 (`colonnade_confrontation`, architectural wide `fov: 36`):** Anh Long leans on his leased white VF 9 reaching for Trang's camera; Phong steps in and plucks Long's sunglasses.
  - **Anh Long (EN/VI):** "Delete the shots, sweetheart. Private event founders don't do unflattering candid angles on VinUni property." / "Xóa ảnh đi em gái. Nhà sáng lập sự kiện cao cấp không thích mấy góc chụp lén xấu xí ngay sân VinUni đâu."
  - **Trang (EN/VI):** "Take your hand off my 50mm lens before I bill you for a new autofocus motor, bro." / "Bỏ tay khỏi ống kính 50mm của tôi ra trước khi tôi bắt anh đền mô-tơ lấy nét."
  - **Phong (EN/VI):** "Let me help you hold those sunglasses, 'founder.' You must be Anh Long — the guy paying his white VF 9 lease with our 12A1 graduation fund." / "Để em cầm hộ cặp kính râm cho nhé, 'nhà sáng lập'. Anh là anh Long — người đang lấy tiền quỹ tốt nghiệp 12A1 đi trả góp thuê xe VF 9 trắng đúng không?"
- **Shot 2 (`arches_reverse_shots`, crisp OTS `fov: 28`):**
  - **Trang (EN/VI):** "He was just arguing with Khánh under the arches five minutes ago — I got sixteen crisp shots of him flashing a TechnoPark mezzanine pass." / "Anh ta vừa cãi nhau với Khánh dưới mái vòm năm phút trước — tớ chụp được mười sáu tấm nét căng cảnh anh ta khoe thẻ tầng lửng TechnoPark."
  - **Anh Long (EN/VI):** "High-school kids wandering onto VinUni grass with cheap cameras? Boys — take that SD card and escort these clowns back to Sapphire." / "Mấy nhóc cấp ba đi lạc sang bãi cỏ VinUni cầm máy ảnh cùi à? Mấy đứa — thu cái thẻ nhớ rồi tiễn đám hề này về Sapphire."
  - **Phong (EN/VI):** "Stay behind the arches, Trang. This'll take thirty seconds." / "Đứng sau mái vòm nhé Trang. Xử gọn trong ba mươi giây thôi."

---

## 6. `act3_end` — "Under the Red Star"
**Anchors:** `technopark_fountain` → `ngoc_trai_villa` · **20:24 Night**

- **Shot 1 (`vf9_steam_invoice`, low silhouette against TechnoPark's red LED star `fov: 34` + insert `fov: 22` on Signed Invoice):** Long's rented VF 9 sits stalled and venting white radiator steam (zero fire).
  - **Anh Long (EN/VI):** "Stop hitting the bumper!! That VF 9 is a rental!! Look at the radiator steam — my security deposit is toast!!" / "Đừng đập cản xe nữa!! Con VF 9 này anh đi thuê!! Nhìn hơi nước bốc lên kìa — bay sạch tiền cọc của anh rồi!!"
  - **Phong (EN/VI):** "No fire, just steam — relaxed rental return. Pop the trunk and hand over the signed event invoice, Long, or I test Chú Tám's One-Inch Punch on your passenger door." / "Không cháy nổ đâu, chỉ xì hơi nước thôi — vẫn trả xe được. Mở cốp đưa tờ hóa đơn sự kiện có chữ ký đây anh Long, không thì em thử cú Thốn Kình chú Tám dạy lên cánh cửa ghế phụ đấy."
  - **Anh Long (EN/VI):** "Take the whole folder! Take it! Every receipt — the VIP stage, the club tabs, even the twenty-five million pink foam prank Khánh signed off on! Tell him I'm moving my office to Cầu Giấy!" / "Cầm hết cả tập hồ sơ đi! Cầm đi! Đủ từng hóa đơn — sân khấu VIP, nợ quán bar, tới cả khoản 25 triệu mua bọt hồng mà Khánh ký duyệt! Nhắn nó anh chuyển văn phòng sang Cầu Giấy đây!"
  - **Phong (EN/VI):** "Got the signed invoice, Nam. Blast a photo straight into the 12A1 class group chat." / "Lấy được hóa đơn có chữ ký rồi Nam ơi. Bắn ảnh thẳng vào nhóm chat lớp 12A1 ngay đi."
  - **Nam (EN/VI):** "Sent! Forty read receipts in three seconds — Khánh's phone is about to melt!" / "Gửi rồi! Bốn chục người đã xem trong ba giây — điện thoại thằng Khánh sắp nóng chảy rồi!"
- **Shot 2 (`khanh_villa_panic`, tight phone-glow close-up `fov: 25` at `ngoc_trai_villa`):**
  - **Khánh (EN/VI):** "No, no, no—forty notifications?! How did {player} get the signed invoice out of Long's trunk?!" / "Không, không, không—bốn chục tin nhắn dồn dập?! Làm sao thằng {player} moi được tờ hóa đơn có chữ ký từ cốp xe anh Long?!"
  - **Khánh (EN/VI):** "If my dad sees Long blew sixty-eight million of class money and my name is on the foam receipt, I'm dead before graduation!" / "Nếu bố tao thấy anh Long nướng sạch 68 triệu quỹ lớp mà còn có tên tao trên hóa đơn bọt hồng thì tao tiêu đời trước ngày tốt nghiệp!"
  - **Khánh (EN/VI):** "Security desk? Double every gate guard on Ngọc Trai Island and the Salt Lagoon bridges tomorrow night! Nobody from Sapphire gets through without a gold wristband!" / "Bàn bảo vệ đấy à? Tăng gấp đôi bảo vệ chốt kín cầu đảo Ngọc Trai với cổng Biển Hồ tối mai! Đứa nào từ Sapphire không có vòng tay vàng thì cấm bén mảng!"

---

## 7. `act4_start` — "War Council in the Alley"
**Anchor:** `old_village_shack` · **19:00 Night (Warm Tungsten Bulb)**

- **Shot 1 (`alley_hand_wrap_dolly`, circular dolly `fov: 32`):** Chú Tám wraps white boxing tape around Phong's knuckles surrounded by Nam, Tú, and Chi.
  - **Chú Tám (EN/VI):** "Hold still while I wrap your knuckles, {player}. Your Boxing is crisp, your Muay Thai hits heavy, and your Wing Chun centerline doesn't flinch anymore." / "Giữ yên tay để chú quấn băng khớp tay, {player}. Boxing của cháu đã gọn, Muay Thái ra đòn nặng, còn trung tuyến Vịnh Xuân thì không hề nao núng nữa rồi."
  - **Nam (EN/VI):** "PA speakers are wired into the van, graduation playlist is loaded, and fifty spare wristbands are in my backpack. All we need is one clean break across Ngọc Trai bridge." / "Dàn loa đấu dây gọn trên xe tải, nhạc tốt nghiệp nạp đủ, năm chục vòng tay dự phòng nhét sẵn ba lô. Chỉ cần vượt ngọt cầu Ngọc Trai nữa thôi."
  - **Tú (EN/VI):** "Six Hải Âu scooters are gassed up and ready to pull Chú Hùng's buggies down the north loop whenever you give the word." / "Sáu chiếc xe điện hội Hải Âu sạc đầy pin sẵn sàng kéo dàn xe chú Hùng ra vòng cung phía Bắc bất cứ lúc nào em ra hiệu."
- **Shot 2 (`ally_sendoff`, `fov: 30`):**
  - **Chi (EN/VI):** "And I've got the side-hut keys to the Salt Lagoon pier. Just promise me one thing, {player} — whatever you do to my brother tonight, decide whether you want to blow him up on the big screen, fight him clean, or make him pay up." / "Còn tớ cầm sẵn chìa khóa chòi bên hông cầu cảng Biển Hồ. Hứa với tớ một điều thôi, {player} — tối nay xử ông anh tớ thế nào thì chọn cho dứt khoát: bêu lên màn hình lớn, đánh sòng phẳng, hay ép nó nôn tiền."
  - **Chú Tám (EN/VI):** "Remember the centerline. Keep it non-lethal, don't break anything expensive — and make sure every kid in your grade walks onto that beach with their head high." / "Nhớ giữ trung tuyến. Đánh gọn đừng làm ai bị thương, đừng đập đồ đắt tiền — và đưa cả khối của cháu bước lên bãi cát ngẩng cao đầu."
  - **Phong (EN/VI):** "Ten days are up. Let's go crash our own graduation." / "Hết đúng mười ngày rồi. Đi quậy tung lễ tốt nghiệp của chính mình thôi."

---

## 8. `act4_end` — "Last Bell on the Pier" (3 Conditional Branches)
**Anchors:** `lagoon_pier` / `lagoon_palm_huts` · **19:48 Night (String Lights + Fireworks)**

### Shared Standoff (`pier_standoff_a` / `pier_standoff_b`)
- **Khánh (EN/VI):** "You brought the whole Sapphire block, the Hải Âu riders, AND my own twin sister onto the Salt Lagoon pier?! Do you know what my dad will do if tonight turns into a scene?!" / "Mày kéo cả hội chung cư Sapphire, hội xe điện Hải Âu, LẪN em gái song sinh của tao lên cầu cảng Biển Hồ luôn á?! Mày có biết bố tao sẽ làm gì nếu đêm nay vỡ trận không?!"
- **Phong (EN/VI):** "Long already blew the 68 million on his VF 9 lease and club tabs, Khánh. I've got the signed invoice right here — foam prank included." / "Anh Long nướng sạch 68 triệu vào tiền thuê VF 9 với nợ bar rồi, Khánh ạ. Hóa đơn có chữ ký tao cầm đây — ghi rõ cả khoản mua bọt hồng."
- **Khánh (EN/VI):** "I... he swore he'd double it by Friday! I just wanted one night where nobody looked down on me! Put that paper away before someone plugs it into the stage projector!" / "Tao... anh ấy thề thứ Sáu sẽ hoàn gấp đôi mà! Tao chỉ muốn có một đêm không ai coi thường tao thôi! Cất tờ giấy đó đi trước khi có đứa cắm lên máy chiếu sân khấu!"
- **Phong (EN/VI):** "Your choice ran out ten days ago, Khánh. Now it's mine." / "Lượt chọn của mày hết từ mười ngày trước rồi, Khánh. Giờ tới lượt tao."

### Branch A · `act4_end_broadcast` ("Exposed on the Big Screen")
- **Nam (EN/VI):** "HDMI locked! Smile for the ten-metre screen, Mr. President! Everybody in 12A1 — meet your missing sixty-eight million!" / "Cắm dây HDMI xong! Cười lên màn hình mười mét đi nào, ngài Lớp trưởng! Cả khối 12A1 ơi — ra xem 68 triệu quỹ lớp đi đâu này!"
- **Cô Lan (EN/VI):** "'Pink party foam — 25 million VND promo budget'? Well, {player}... consider your probation notice officially shredded. Khánh, my office Monday morning at seven-thirty sharp." / "'Bọt tiệc màu hồng — ngân sách quảng bá 25 triệu'? Chà, {player}... coi như tờ theo dõi hạnh kiểm của em chính thức bị xé bỏ. Còn Khánh, sáng thứ Hai đúng bảy rưỡi lên phòng cô."
- **Khánh (EN/VI):** "Okay, okay, turn the projector off!! Security — open the south gate, let everyone onto the sand!!" / "Thôi, thôi tắt máy chiếu đi!! Bảo vệ — mở toang cổng Nam ra, cho cả khối vào bãi cát đi!!"
- **Phong (EN/VI):** "Hit the playlist, Nam. Graduation officially starts now." / "Bật nhạc lên đi Nam. Lễ Trưởng Thành chính thức bắt đầu."

### Branch B · `act4_end_pier_clean` ("Settled Clean on the Round Pier")
- **Khánh (EN/VI):** "Ugh... alright, {player}, you win! Stop hitting — wait, you didn't put the invoice up on the big screen?" / "Ui... được rồi, {player}, mày thắng! Dừng tay đi — khoan, mày không chiếu tờ hóa đơn lên màn hình lớn à?"
- **Phong (EN/VI):** "Your sister asked me not to get you kicked out of the house. Open the south gate, own up to Cô Lan, pay Nam for his speakers, and we're even." / "Em gái mày nhờ tao đừng để bố đuổi mày ra khỏi nhà. Mở toang cổng Nam, tự nhận lỗi với cô Lan, đền tiền loa cho Nam, coi như hòa."
- **Khánh (EN/VI):** "...Deal. You fight like a brick wall, man. Hey — security! Drop the velvet ropes! Everybody from Vinschool 12A1 gets in tonight!" / "...Chốt. Mày đánh như bức tường gạch ấy ông ạ. Này — bảo vệ! Tháo hết dây chắn ra! Tối nay cả khối 12A1 Vinschool vào hết!"
- **Phong (EN/VI):** "Fair fight, fair night. Come grab a soda before Nam blows out the amps." / "Đánh sòng phẳng, chơi sòng phẳng. Ra làm lon nước ngọt trước khi thằng Nam mở loa nổ cầu chì."

### Branch C · `act4_end_deal` ("Hostile Takeover, Open Gates")
- **Phong (EN/VI):** "Simple math, Khánh. Sign over the remaining beach budget, put Nam's band on the main stage, and clear my name with Cô Lan — then this invoice stays folded in my pocket." / "Tính nhẩm đơn giản thôi, Khánh. Ký bàn giao nốt ngân sách bãi biển, đưa ban nhạc của Nam lên sân khấu chính, rồi minh oan cho tao trước mặt cô Lan — thì tờ hóa đơn này nằm yên trong túi tao."
- **Khánh (EN/VI):** "You drive a harder bargain than my dad. Fine — here's the transfer slip and the stage keys. Just don't tell Chi I folded in thirty seconds." / "Mày mặc cả còn gắt hơn bố tao. Được rồi — giấy chuyển khoản với chìa khóa sân khấu đây. Cấm kể với Chi là tao chịu thua trong ba mươi giây nhé."
- **Chi (EN/VI):** "Too late, bro. Heard every word from behind the palm hut. Now unlock that south gate before I borrow your golf cart." / "Muộn rồi ông anh ơi. Em đứng sau chòi lá dừa nghe không sót một chữ nào. Giờ mở cổng Nam nhanh kẻo em mượn luôn xe điện sân golf của anh đấy."
- **Phong (EN/VI):** "Maximum cash, zero detention, everybody on the sand. Happy graduation." / "Tiền đầy túi, hạnh kiểm sạch bong, cả khối tràn ra bãi cát. Chúc mừng tốt nghiệp."

---

## 9. `epilogue` — "Morning Light & The Bus East"
**Anchors:** `lagoon_beach` → `old_village_shack` → `ocp23_bus_stop` · **08:30 Morning**

- **Shot 1 (`graduation_polaroid`):** Conditional Graduation Polaroid (`solo`, `linh`, `my`, `chi`, `trang`, or `multi_jealous` comedic side-eye from `epilogue_photo_variants`).
- **Shot 2 (`township_vignettes`):** Three 4-second neighborhood beats:
  - **Cô Lan (EN/VI):** "Not a single speck of pink foam left on the bonnet. Good luck out there, Class of 12A1." / "Không còn lấy một chấm bọt hồng nào trên nắp ca-pô. Chúc các em khóa 12A1 chân cứng đá mềm."
  - **Chú Hùng (EN/VI):** "Quiet morning on Sapphire Boulevard. Almost miss chasing that kid's Evo200... almost." / "Sáng nay đại lộ Sapphire yên ắng hẳn. Suýt nữa thì nhớ cảm giác đuổi theo con Evo200 của thằng nhóc đó... suýt thôi."
  - **Chú Tám (EN/VI):** "Look at that — framed the class photo right beside my old championship gloves. Stop by for iced tea anytime, {player}." / "Nhìn kìa — chú đóng khung ảnh lớp ngay cạnh đôi găng vô địch cũ rồi. Khi nào rảnh cứ ghé ngõ uống trà đá nhé {player}."
- **Shot 3 (`ocp23_bus_east_hook`, insert on `epilogue_ticket` at **`Bến trả OCP 2-3`** beside VinUni):**
  - **Nam (EN/VI):** "One week since graduation, zero BQL warrants, and look what just pulled into Bến trả OCP 2-3!" / "Một tuần sau lễ tốt nghiệp, không một giấy triệu tập BQL nào, và nhìn xem xe gì vừa cập Bến trả OCP 2-3 kìa!"
  - **Nam (EN/VI):** "Two tickets on the green VinBus straight across the ring road to Ocean Park 2 & 3! Royal Wave Park opens its summer stage next week — and they need a live band." / "Hai vé VinBus xanh chạy thẳng qua vành đai sang Ocean Park 2 & 3! Sân khấu mùa hè Công viên Sóng tuần sau mở cửa — và họ đang tìm ban nhạc diễn sống."
  - **Phong (EN/VI):** "Ocean Park 2 and 3, huh? First let's finish our iced coffee at Hải Âu. Then we'll see what kind of trouble is waiting east of the bridge." / "Ocean Park 2 với 3 hả? Uống hết cốc cà phê sữa đá ngoài Hải Âu đã. Rồi tính tiếp xem phía đông cây cầu có trò gì vui đang chờ."
  - *Seamless handoff to permanent Ocean Park 1 Free Roam.*

---

## 10. Repeatable Busted Comedy Cutscenes (`busted_bql` & `busted_school`)

- **`busted_bql` (`sapphire_s1_plaza`):** Chú Hùng pours iced tea, issues a capped residential fine (`{fine}` VND), hands back Phong's helmet, and shoos him back out (`busted_bql:0..2`).
- **`busted_school` (`vinschool_yard`):** Cô Lan inspects Phong's spotless whiteboard wipe, confirms graduation is still on, and sends him back to the courtyard (`busted_school:0..2`).

---

## 11. Mission-Success Stingers (All 17 Missions · `story/missions.json`)

Every mission from `m0_eighteen` through `m16_last_bell_pier` ends with its locked bilingual `stinger` line in `story/missions.json` + a 5-second world hold and styled VND/Unlock reward card (`game/ui/card.gd`) — zero abrupt endings.
