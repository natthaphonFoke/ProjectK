# G011: รายการภาพที่อยากได้จาก Gemini สำหรับทำ 3D

แทน G010 และข้อความใน G009 ใช้ไฟล์นี้ไฟล์เดียว

- เปิดแชตใหม่ต่อหนึ่งภาพ แนบภาพที่ระบุ (อยู่ใน `assets/incoming/`) แล้วก๊อปทั้งกล่อง
- บันทึกผลตามชื่อที่บอกใน `assets/incoming/` หรือส่งให้ Claude ในแชต
- ได้แล้ว ไม่ต้องขอซ้ำ: 01 บ้านป่า, 02 โรงเตี๊ยม, 03 ชาวไร่, 04 ศาลากลาง, 06 โรงขุดหิน, 07 บ้านนายพราน, 08 โรงตัดไม้, 09 โรงนา, 05 โกดัง, 10-12 บ้านเพิ่ม, 16-19 พื้นดิน
- **ขอต่อได้เลย:** ไม่มี ภาพที่เกมใช้ตอนนี้ครบแล้ว
- พักไว้ก่อน: 13-15 ชาวบ้าน ใช้ชาวไร่เปลี่ยนสีเสื้อไปก่อน
- อาคารชุดเก่า (G007) เลิกใช้แล้วเช่นกัน ทุกหลังออกแบบใหม่ให้เข้ากับ `G010-houses.jpg`
- คนยึดสไตล์จาก `G011-people-*.jpg` ไม่ใช้คนชุดเก่า (G007) แล้ว
- ดอกไม้ หิน และของตกแต่ง **ไม่ต้องขอเพิ่ม**

## ชุดที่ 1: ทดสอบปั้นคน 1 ภาพ

### 03 ชาวไร่ (ทดสอบปั้นคน) (ได้แล้ว)
แนบ: `G011-people-villagers.jpg`  
บันทึกเป็น: `G011-03-farmer.jpg`

```text
Draw a character turnaround sheet for 3D modelling of ONE person from the attached sheet: the smiling young man in the olive vest (first from the left).
Keep the same face, hair, clothes and colours. Clean hand-painted game art.

LAYOUT: wide 16:9 image, plain light grey background. Four full-body views in one row at the same scale on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Head, shoulders, belt, hands and feet line up exactly across all views.

POSE: relaxed A-pose, arms straight and held about 45 degrees away from the body, legs slightly apart, hands open and empty. The same pose in every view. Flat orthographic views, no perspective.

Separately at the far right: his rake alone, seen flat from the side.

Even light, no cast shadows, no text, labels or watermarks.
```

## ชุดที่ 2: อาคารที่เกมใช้ตอนนี้

### 04 ศาลากลาง (ได้แล้ว)
แนบ: `G010-houses.jpg`  
บันทึกเป็น: `G011-04-town-hall.jpg`

```text
Draw an architectural turnaround sheet for 3D modelling of ONE building: the town hall of a small medieval town, the most important building in the town. Pale cream stone ground floor with an open arcade of three round arches on the front, timber-framed upper floor with cream plaster and tall windows, steep orange-red tiled roof, and a slim square clock tower with a pointed blue slate roof rising from the centre of the front. Square footprint. The arcade side is the FRONT. No banners, no writing on the clock.

Match the clean hand-painted style, warm cheerful colours and line quality of the attached G010-houses.jpg.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and porches are in matching positions in every view. Invent simple, plausible walls for any side the attached picture does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, tools, people, text, labels or watermarks. Even light, no cast shadows on the ground. Original design, not taken from any existing film, anime or game.
```

### 05 โกดัง
แนบ: `G010-houses.jpg`  
บันทึกเป็น: `G011-05-storehouse.jpg`

```text
Draw an architectural turnaround sheet for 3D modelling of ONE building: a town storehouse for wood, stone and food. Sturdy warm fieldstone ground floor, timber-planked upper loft that juts out slightly, orange-brown tiled roof with a gable at each end. Wide double doors in the front gable, a loft hatch above them with a wooden hoist beam and pulley, small barred windows on the long sides. Square footprint. The gable with the double doors is the FRONT, doors closed.

Match the clean hand-painted style, warm cheerful colours and line quality of the attached G010-houses.jpg.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and porches are in matching positions in every view. Invent simple, plausible walls for any side the attached picture does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, tools, people, text, labels or watermarks. Even light, no cast shadows on the ground. Original design, not taken from any existing film, anime or game.
```

### 06 โรงขุดหิน (ได้แล้ว)
แนบ: `G010-houses.jpg`  
บันทึกเป็น: `G011-06-quarry.jpg`

```text
Draw an architectural turnaround sheet for 3D modelling of ONE building: a stonecutter's workshop. The left half is a small closed room of pale rough stone blocks with a door and one window; the right half is an open work shelter on thick timber posts with a stone back wall. One low grey slate roof covers both halves, with a short stone chimney over the closed room. Square footprint. The long side showing both halves is the FRONT. No crane and no loose stone blocks.

Match the clean hand-painted style, warm cheerful colours and line quality of the attached G010-houses.jpg.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and porches are in matching positions in every view. Invent simple, plausible walls for any side the attached picture does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, tools, people, text, labels or watermarks. Even light, no cast shadows on the ground. Original design, not taken from any existing film, anime or game.
```

### 07 บ้านนายพราน (ได้แล้ว)
แนบ: `G010-houses.jpg`  
บันทึกเป็น: `G011-07-hunter.jpg`

```text
Draw an architectural turnaround sheet for 3D modelling of ONE building: a hunter's lodge at the edge of the forest. Low fieldstone base, dark brown timber walls with small panels of cream plaster, steep mossy brown shingle roof reaching low on both sides, carved crossed beam ends at the top of the gables, a stone chimney on the left side and a small open drying porch on the right side. A pair of antlers above the arched front door. Square footprint. The gable with the door is the FRONT.

Match the clean hand-painted style, warm cheerful colours and line quality of the attached G010-houses.jpg.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and porches are in matching positions in every view. Invent simple, plausible walls for any side the attached picture does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, tools, people, text, labels or watermarks. Even light, no cast shadows on the ground. Original design, not taken from any existing film, anime or game.
```

### 08 โรงตัดไม้ (ได้แล้ว)
แนบ: `G010-houses.jpg`  
บันทึกเป็น: `G011-08-woodcutter-lodge.jpg`

```text
Draw an architectural turnaround sheet for 3D modelling of ONE building: a woodcutter's workshop: one closed log room on the left half and an open timber work shelter on the right half, under a single green shingle roof. Square footprint. The long side showing both halves is the FRONT.

Match the clean hand-painted style, warm cheerful colours and line quality of the attached G010-houses.jpg.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and porches are in matching positions in every view. Invent simple, plausible walls for any side the attached picture does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, tools, people, text, labels or watermarks. Even light, no cast shadows on the ground. Original design, not taken from any existing film, anime or game.
```

### 09 โรงนา (ได้แล้ว)
แนบ: `G010-houses.jpg`  
บันทึกเป็น: `G011-09-farm-barn.jpg`

```text
Draw an architectural turnaround sheet for 3D modelling of ONE building: a small farm barn with weathered red-brown plank walls on a fieldstone base, a steep straw roof, double doors and a hayloft hatch in the front gable. Square footprint. The gable with the doors is the FRONT.

Match the clean hand-painted style, warm cheerful colours and line quality of the attached G010-houses.jpg.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and porches are in matching positions in every view. Invent simple, plausible walls for any side the attached picture does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, tools, people, text, labels or watermarks. Even light, no cast shadows on the ground. Original design, not taken from any existing film, anime or game.
```

## ชุดที่ 3: บ้านเพิ่ม

### 10 บ้านหลังคาแดงมีซุ้มเสา
แนบ: `G010-houses.jpg`  
บันทึกเป็น: `G011-10-arcade-house.jpg`

```text
Draw an architectural turnaround sheet for 3D modelling of ONE building: a timber-framed house with a red tiled roof, two dormers and an open arcade on wooden posts. The long arcade side is the FRONT.

It is in the attached G010-houses.jpg (bottom right). Take only that building. Match the clean hand-painted style, warm cheerful colours and line quality of the attached sheet.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and porches are in matching positions in every view. Invent simple, plausible walls for any side the attached picture does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, tools, people, text, labels or watermarks. Even light, no cast shadows on the ground. Original design, not taken from any existing film, anime or game.
```

### 11 บ้านปูนเก่า
แนบ: `G010-houses.jpg`  
บันทึกเป็น: `G011-11-old-house.jpg`

```text
Draw an architectural turnaround sheet for 3D modelling of ONE building: an old grey plaster house with a slate roof, a balcony and a stone archway. Repair the hole in the roof. The balcony side is the FRONT. No ladder.

It is in the attached G010-houses.jpg (bottom middle). Take only that building. Match the clean hand-painted style, warm cheerful colours and line quality of the attached sheet.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and porches are in matching positions in every view. Invent simple, plausible walls for any side the attached picture does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, tools, people, text, labels or watermarks. Even light, no cast shadows on the ground. Original design, not taken from any existing film, anime or game.
```

### 12 บ้านใหญ่ (จากบ้าน 4 หลังรวมกัน)
แนบ: `G010-houses.jpg`  
บันทึกเป็น: `G011-12-big-house.jpg`

```text
Draw an architectural turnaround sheet for 3D modelling of ONE building: a grand three-storey family house for a rich household: stone ground floor, two timber-framed upper floors with cream plaster, three equal gables side by side on the front, one large red tiled roof behind them, two chimneys. Square footprint, clearly twice as wide as a cottage. The three-gable side is the FRONT.

Match the clean hand-painted style, warm cheerful colours and line quality of the attached G010-houses.jpg.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and porches are in matching positions in every view. Invent simple, plausible walls for any side the attached picture does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, tools, people, text, labels or watermarks. Even light, no cast shadows on the ground. Original design, not taken from any existing film, anime or game.
```

## ชุดที่ 4: ชาวบ้าน (ทดสอบปั้นคนผ่านแล้ว ขอได้เลย)

### 13 คนตัดไม้ (ออกแบบใหม่) (ได้แล้ว)
แนบ: `G011-people-villagers.jpg`  
บันทึกเป็น: `G011-13-woodcutter.jpg`

```text
Draw a character turnaround sheet for 3D modelling of ONE new person who belongs to the same game as the people in the attached sheet: a woodcutter: a sturdy man of about forty with short dark blond hair and a trimmed beard, rust-red wool shirt with rolled sleeves, dark brown leather vest, wide belt, grey-brown trousers, work boots.
Same drawing style, proportions and level of detail as the attached sheet, but do not copy any person in it.

LAYOUT: wide 16:9 image, plain light grey background. Four full-body views in one row at the same scale on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Head, shoulders, belt, hands and feet line up exactly across all views.

POSE: relaxed A-pose, arms straight and held about 45 degrees away from the body, legs slightly apart, hands open and empty. The same pose in every view. Flat orthographic views, no perspective.

Separately at the far right: his felling axe alone, seen flat from the side.

Even light, no cast shadows, no text, labels or watermarks.
```

### 14 คนขุดหิน (ได้แล้ว)
แนบ: `G011-people-villagers.jpg`  
บันทึกเป็น: `G011-14-miner.jpg`

```text
Draw a character turnaround sheet for 3D modelling of ONE person from the attached sheet: the woman with the brown braid, teal shirt and leather apron (fourth from the left).
Keep the same face, hair, clothes and colours. Clean hand-painted game art.

LAYOUT: wide 16:9 image, plain light grey background. Four full-body views in one row at the same scale on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Head, shoulders, belt, hands and feet line up exactly across all views.

POSE: relaxed A-pose, arms straight and held about 45 degrees away from the body, legs slightly apart, hands open and empty. The same pose in every view. Flat orthographic views, no perspective.

Separately at the far right: a pickaxe alone, seen flat from the side.

Even light, no cast shadows, no text, labels or watermarks.
```

### 15 นายพราน (ได้แล้ว)
แนบ: `G011-people-fighters.jpg`  
บันทึกเป็น: `G011-15-hunter.jpg`

```text
Draw a character turnaround sheet for 3D modelling of ONE person from the attached sheet: the archer in the green hooded cloak (fifth from the left). Hood down, no quiver on the back.
Keep the same face, hair, clothes and colours. Clean hand-painted game art.

LAYOUT: wide 16:9 image, plain light grey background. Four full-body views in one row at the same scale on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Head, shoulders, belt, hands and feet line up exactly across all views.

POSE: relaxed A-pose, arms straight and held about 45 degrees away from the body, legs slightly apart, hands open and empty. The same pose in every view. Flat orthographic views, no perspective.

Separately at the far right: the bow and the quiver of arrows, each seen flat from the side.

Even light, no cast shadows, no text, labels or watermarks.
```

## ชุดที่ 5: พื้นดิน

### 16 หญ้า
แนบ: ไม่ต้องแนบ  
บันทึกเป็น: `G011-16-grass.jpg`

```text
Create a seamless tileable ground texture for a 3D city-building game: short meadow grass with slight colour variation and a few tiny flowers.

Square 1:1 image filled edge to edge. Seen from straight above, completely flat, no perspective. The left edge continues into the right edge and the top edge into the bottom edge with no visible seam. Even detail everywhere, no single feature that stands out, because the image repeats many times.

Clean hand-painted style, warm natural colours, low contrast so buildings stand out on top of it. Even light, no cast shadows. No objects, no border, no text, no watermark.
```

### 17 ทางดิน
แนบ: ไม่ต้องแนบ  
บันทึกเป็น: `G011-17-dirt.jpg`

```text
Create a seamless tileable ground texture for a 3D city-building game: a packed dirt path with small pebbles.

Square 1:1 image filled edge to edge. Seen from straight above, completely flat, no perspective. The left edge continues into the right edge and the top edge into the bottom edge with no visible seam. Even detail everywhere, no single feature that stands out, because the image repeats many times.

Clean hand-painted style, warm natural colours, low contrast so buildings stand out on top of it. Even light, no cast shadows. No objects, no border, no text, no watermark.
```

### 18 ถนนปูหิน
แนบ: ไม่ต้องแนบ  
บันทึกเป็น: `G011-18-cobble.jpg`

```text
Create a seamless tileable ground texture for a 3D city-building game: a street of irregular flat paving stones in warm grey and sand colours, with a little grass in the gaps.

Square 1:1 image filled edge to edge. Seen from straight above, completely flat, no perspective. The left edge continues into the right edge and the top edge into the bottom edge with no visible seam. Even detail everywhere, no single feature that stands out, because the image repeats many times.

Clean hand-painted style, warm natural colours, low contrast so buildings stand out on top of it. Even light, no cast shadows. No objects, no border, no text, no watermark.
```

### 19 ดินแปลงไร่
แนบ: ไม่ต้องแนบ  
บันทึกเป็น: `G011-19-field.jpg`

```text
Create a seamless tileable ground texture for a 3D city-building game: ploughed brown farm soil with straight parallel furrows running from top to bottom.

Square 1:1 image filled edge to edge. Seen from straight above, completely flat, no perspective. The left edge continues into the right edge and the top edge into the bottom edge with no visible seam. Even detail everywhere, no single feature that stands out, because the image repeats many times.

Clean hand-painted style, warm natural colours, low contrast so buildings stand out on top of it. Even light, no cast shadows. No objects, no border, no text, no watermark.
```

## ชุดที่ 6: ทำทีหลังได้ (ยังไม่มีในเกม)

### 20 ศาลาตลาด
แนบ: `G010-landmarks.jpg`  
บันทึกเป็น: `G011-20-market-hall.jpg`

```text
Draw an architectural turnaround sheet for 3D modelling of ONE building: an open market hall with a slate roof and timber posts. The long side is the FRONT. No stalls or goods.

It is in the attached G010-landmarks.jpg (bottom right). Take only that building. Match the clean hand-painted style, warm cheerful colours and line quality of the attached sheet.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and porches are in matching positions in every view. Invent simple, plausible walls for any side the attached picture does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, tools, people, text, labels or watermarks. Even light, no cast shadows on the ground. Original design, not taken from any existing film, anime or game.
```

### 21 ประตูเมือง
แนบ: `G010-landmarks.jpg`  
บันทึกเป็น: `G011-21-town-gate.jpg`

```text
Draw an architectural turnaround sheet for 3D modelling of ONE building: a town gate with two different towers and blue roofs. The side with the arch is the FRONT.

It is in the attached G010-landmarks.jpg (top right). Take only that building. Match the clean hand-painted style, warm cheerful colours and line quality of the attached sheet.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and porches are in matching positions in every view. Invent simple, plausible walls for any side the attached picture does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, tools, people, text, labels or watermarks. Even light, no cast shadows on the ground. Original design, not taken from any existing film, anime or game.
```

### 22 โบสถ์หอระฆัง
แนบ: `G010-landmarks.jpg`  
บันทึกเป็น: `G011-22-chapel.jpg`

```text
Draw an architectural turnaround sheet for 3D modelling of ONE building: a stone chapel with a bell tower. The long side with the tall windows is the FRONT. Replace every cross with a simple four-pointed star.

It is in the attached G010-landmarks.jpg (top left). Take only that building. Match the clean hand-painted style, warm cheerful colours and line quality of the attached sheet.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and porches are in matching positions in every view. Invent simple, plausible walls for any side the attached picture does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, tools, people, text, labels or watermarks. Even light, no cast shadows on the ground. Original design, not taken from any existing film, anime or game.
```

## ชุดที่ 5: ต้นไม้ 3 ภาพ

ต้นไม้ไม่ต้องขอ 5 ด้านแบบบ้าน เพราะทุกด้านคล้ายกัน และใบเล็กๆ ปั้นจากภาพทั้งต้นไม่ได้
ใช้ภาพทรงต้นเป็นแบบ แล้วใช้กิ่งใบกับเปลือกไม้มาประกอบเป็นต้นจริง

### 20 ทรงต้นไม้ (ได้แล้ว)
แนบ: `G010-houses.jpg`  
บันทึกเป็น: `G011-trees.jpg`

```text
Draw a tree design sheet for 3D modelling, in the same hand-painted fantasy game art style as the attached houses. Do not draw any houses.

LAYOUT: wide 16:9 image, plain light grey background. Five trees in one row, evenly spaced, standing on one ground line, all at the same scale, none touching another. Below each tree, the same tree seen straight from above.

TREES, left to right:
1. A broad old oak with a thick trunk, visible main branches and separate rounded clumps of leaves with gaps of sky between them.
2. A slender birch with white bark and a light, airy crown.
3. A tall, narrow spruce with layered drooping branches and a bit of trunk showing at the bottom.
4. A round apple tree with a short crooked trunk and a few red apples.
5. A young maple with a slightly uneven crown and warm green leaves.

STYLE: natural and graceful shapes, not perfect balls or cones. Soft painted leaves with lighter tops and darker undersides. Rich, slightly muted greens.

Flat side view with no perspective. Even light, no cast shadows on the ground, no text, labels or watermarks.
```

### 21 กิ่งใบ (สำคัญที่สุด) (ได้แล้ว)
แนบ: ภาพข้อ 20 ที่ได้มา  
บันทึกเป็น: `G011-branches.jpg`

```text
Draw a sheet of single leafy branches for a 3D game, matching the leaves and colours of the trees in the attached image.

LAYOUT: square 1:1 image on a completely flat, pure white background. A grid of 3 columns and 3 rows, one branch in the centre of each cell, with wide empty space between them. No branch touches another or the edge of the image.

ROW 1: three different oak branches. ROW 2: one birch branch, one maple branch, one apple branch with two small red apples. ROW 3: two different spruce branches with drooping needles, and one low leafy bush clump.

EACH BRANCH: one full, dense spray of leaves seen flat from the front, stem at the bottom, leaves fanning up and out. Clear, crisp leaf outline against the white. Individual leaves are fairly large and easy to read.

Even, flat light. No shadows on the background, no gradients, no grass, no whole trees, no text, labels, grid lines or watermarks.
```

### 22 เปลือกไม้ (ไม่ต้องขอแล้ว ใช้ลายจากภาพข้อ 20)
แนบ: ภาพข้อ 20 ที่ได้มา  
บันทึกเป็น: `G011-bark.jpg`

```text
Draw three tree bark textures for a 3D game, in the same hand-painted style as the attached image.

LAYOUT: square 1:1 image divided into three equal vertical strips side by side that fill the whole image, with hard straight edges between them and no gaps or borders.

LEFT STRIP: rough brown oak bark with deep vertical cracks and a little moss. MIDDLE STRIP: white birch bark with short dark horizontal marks. RIGHT STRIP: reddish brown spruce bark with small scales.

Each strip is flat bark seen straight on, evenly lit from edge to edge, with no trunk outline, no rounding, no shadows and no background. The top edge continues seamlessly into the bottom edge.

No leaves, text, labels or watermarks.
```
