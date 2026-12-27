# G013: ออกแบบหน้าจอเกม (HUD) ให้สวย ใช้รูปและสัญลักษณ์แทนตัวหนังสือ

ทำสองขั้น อย่าข้าม: ขั้นที่ 1 เลือกหน้าตาทั้งจอก่อน ขั้นที่ 2 ค่อยขอไอคอนและกรอบทีละแผ่นจากแบบที่เลือก

- เปิดแชตใหม่ต่อหนึ่งภาพ
- แนบ `assets/incoming/G013-town.jpg` (ภาพเมืองจริงในเกม) เป็นภาพแรก
- มีภาพหน้าจอเกมที่ชอบให้แนบเป็นภาพที่สอง ไม่มีก็ใช้ได้
- วางผลที่ `assets/incoming/` หรือส่งในแชตให้ Claude

## ขั้นที่ 1: ภาพรวมทั้งหน้าจอ
วางกล่อง "ส่วนกลาง" แล้วต่อด้วยกล่องสไตล์หนึ่งกล่อง ลองครบ 3 สไตล์แล้วเลือกอันที่ชอบ
บันทึกเป็น: `G013-A.jpg`, `G013-B.jpg`, `G013-C.jpg`

### ส่วนกลาง (ใช้ทุกสไตล์)
```text
Design the complete in-game interface (HUD) for a cosy medieval fantasy city-building game on PC. Show it as one finished 16:9 screenshot at 1920x1080, with the interface laid over the first attached image, which is the real game. Keep that town unchanged and clearly visible behind the interface. If I attach a second image, match its level of polish, materials and lighting, but do not copy its icons, logo, characters or ornaments.

MAIN IDEA: the interface speaks through pictures, not words. Every button is a small hand-painted object or a miniature 3D model with real volume, light and shadow, like a tiny treasure you want to pick up. No flat one-colour line icons. No words or letters anywhere. Only plain numbers are allowed.

LAYOUT, small and tidy, hugging the edges so at least 75 percent of the town stays visible:
- TOP LEFT: a round clock showing the sun by day and the moon by night on a turning disc, with a small season emblem and the day number 12. Next to it, four small round buttons: pause, play, fast, very fast.
- LEFT EDGE under the clock: four round hero portraits (axe warrior, shield guardian, archer, mage), each with a thin health ring and a small level number.
- TOP CENTRE: one slim resource bar. Twelve small painted objects, each followed by a number: villagers, gold coins, wood logs, stone, wheat, meat, bread, wool, blue cloth, ale mug, iron ore, tools.
- TOP RIGHT: eight round buttons in one row: world map, festival bunting, villagers, storehouse, open door for newcomers, settings, help, save book.
- RIGHT EDGE: one small goal card with four rows. Each row is a small picture and a progress bar with a number such as 12/20.
- BOTTOM CENTRE: the building tray. A row of seven round category medallions (house, axe and log, wheat, castle, hill, flower, gift). Below it, a row of eight picture cards. Each card shows a miniature 3D building on a small round piece of land: painted cottage group, storehouse, tavern, training yard, watermill, bakery, stone road, hammer for demolishing. Under each picture, two tiny resource icons with numbers for the cost. One card is selected and glows.
- BOTTOM RIGHT: four small war banners on poles: red with crossed swords, blue with a shield, gold with an eye, and a horn for retreat.

QUALITY: polished commercial game interface, consistent light from the upper left, clear silhouettes that still read at 32 pixels, strong contrast against both bright grass and dark night scenes. Original design. No text, no logo, no watermark, no mouse cursor.

STYLE:
```

### สไตล์ A: ดอกแสงจันทร์ (สว่าง นุ่ม เหมือนนิทาน) แนะนำ
```text
Quiet, nostalgic high-fantasy storybook. Panels of warm ivory porcelain and thin cream parchment with delicate pale-gold filigree edges. Small glowing pale-blue five-petal flowers and soft green leaves grow from the corners. Buttons are ivory medallions with a fine gold rim. Airy, elegant and gentle, never heavy.
```

### สไตล์ B: งานไม้แกะสลัก (อบอุ่น เหมือนของทำมือในหมู่บ้าน)
```text
Handmade village craft. Panels of honey-coloured carved wood with softly rounded edges, brass corner pieces, and watercolour parchment inside. A little ivy, wild flowers and hanging cloth pennants as trim. Buttons are carved wooden discs with a painted object standing out in relief. Warm, sunny and cosy.
```

### สไตล์ C: อัญมณีและทอง (หรู สีสด)
```text
Precious enamel and jewels. Panels of deep teal glass enamel with soft inner glow and slim polished gold frames shaped like curling vines. Icons are glossy, colourful miniature sculptures that sit in gold settings like gems. Selected items shine with warm golden light. Rich and magical, but clean and uncluttered.
```

### ถ้าผลยังไม่ถูกใจ
```text
Keep the same style and layout. Change only this: every icon must be a small painted 3D object with volume, light and shadow, not a flat symbol. Remove all words and letters. Make the panels smaller and thinner so more of the town is visible.
```

## ขั้นที่ 2: แผ่นไอคอนและกรอบ (ทำหลังเลือกสไตล์แล้ว)
แนบภาพที่เลือกจากขั้นที่ 1 ทุกครั้ง พื้นหลังเป็นสีชมพูบานเย็นเพื่อให้ Claude ตัดพื้นหลังออกได้ อย่าขอพื้นหลังโปร่งใส

### 2.1 ของในคลัง 12 ชิ้น → `G013-goods.jpg`
```text
Using exactly the icon style, materials and lighting of the attached interface, draw a sheet of 12 separate game icons in a grid of 4 columns and 3 rows. Every icon is centred in its own equal square, the same visual size, with wide empty space around it, and nothing touches or overlaps. Background: one flat pure magenta colour #FF00FF everywhere, no gradient, no shadow on the background, no frames, no grid lines. Do not use magenta or pink inside the icons.
Order, left to right, top to bottom: two villagers' heads; stack of gold coins; three wood logs; pile of grey stone blocks; wheat sheaf; roast meat on the bone; round loaf of bread; ball of white wool; folded blue cloth; foaming ale mug; chunk of iron ore with copper-coloured veins; crossed hammer and saw.
No text, numbers, labels or watermark.
```

### 2.2 ปุ่มเมนูและเวลา 16 ชิ้น → `G013-menu.jpg`
```text
Using exactly the icon style, materials and lighting of the attached interface, draw a sheet of 16 separate game icons in a grid of 4 columns and 4 rows. Draw only the object, without the round button behind it. Every icon is centred in its own equal square, the same visual size, with wide empty space around it, and nothing touches or overlaps. Background: one flat pure magenta colour #FF00FF everywhere, no gradient, no shadow on the background, no frames, no grid lines. Do not use magenta or pink inside the icons.
Order, left to right, top to bottom: folded world map; festival bunting with a lantern; two villagers waving; small storehouse with crates; open wooden door with light inside; brass gear; open book with a question-mark-shaped ribbon; closed leather book with a bookmark; hourglass lying on its side (pause); single golden arrow pointing right (play); two golden arrows pointing right; three golden arrows pointing right; crescent moon with a star; magnifying eye glass; golden cross for closing; golden tick mark.
No text, numbers, labels or watermark.
```

### 2.3 หมวดก่อสร้าง ธง ฤดู และอารมณ์ 20 ชิ้น → `G013-signs.jpg`
```text
Using exactly the icon style, materials and lighting of the attached interface, draw a sheet of 20 separate game icons in a grid of 5 columns and 4 rows. Draw only the object, without any button behind it. Every icon is centred in its own equal square, the same visual size, with wide empty space around it, and nothing touches or overlaps. Background: one flat pure magenta colour #FF00FF everywhere, no gradient, no shadow on the background, no frames, no grid lines. Do not use magenta or pink inside the icons.
Row 1: small cottage; axe in a log; wheat and carrot basket; castle; green hill with a waterfall.
Row 2: flower pot; wrapped gift; red banner with crossed swords; blue banner with a shield; gold banner with an eye.
Row 3: curved signal horn; spring blossom branch; summer sun; autumn leaf; winter snowflake.
Row 4: five round friendly faces from left to right: furious, sad, calm, happy, overjoyed.
No text, numbers, labels or watermark.
```

### 2.4 กรอบและปุ่มเปล่า → `G013-frames.jpg`
```text
Using exactly the materials and ornament of the attached interface, draw a sheet of empty interface parts seen perfectly flat from the front, with no perspective. Wide empty space between the parts, nothing touches or overlaps. Background: one flat pure magenta colour #FF00FF everywhere, no gradient, no shadow on the background.
Parts: 1) one large empty window frame, landscape, ornament only in the four corners, and the straight edges between the corners completely plain and even so they can be stretched; 2) one small empty panel frame made the same way; 3) one empty picture card, normal; 4) the same card, selected and glowing; 5) one empty round button, normal; 6) the same round button, pressed; 7) one empty rectangular button, normal; 8) the same button, pressed; 9) one thin horizontal divider with a small ornament in the middle; 10) one empty round portrait frame; 11) one round clock ring without a disc; 12) one empty progress bar and the same bar full.
All parts are empty inside. No text, numbers, icons, labels or watermark.
```

## เกณฑ์ตรวจ
- ไม่มีตัวหนังสือ ไอคอนมีมิติ ไม่ใช่เส้นแบน และแยกออกจากกันได้แม้ย่อเหลือ 32 พิกเซล
- แผ่นไอคอนพื้นชมพูล้วน ไม่มีเงาบนพื้น ไม่มีชิ้นไหนแตะกัน
- กรอบ: ขอบตรงระหว่างมุมเรียบเท่ากันตลอด ไม่อย่างนั้นยืดแล้วเพี้ยน
- รูปอาคารบนการ์ด Claude ถ่ายจากโมเดลจริงในเกมเอง ไม่ต้องขอจาก Gemini
