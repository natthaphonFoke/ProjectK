# G002 ปรับสไตล์ให้เป็นภาพในเกม

**เลิกใช้ข้อ A แล้ว:** ผล `G002-A1.jpg` เป็นแค่กระท่อมเดิมทาสีใหม่ เจ้าของโปรเจคไม่รับ
เพราะแนบภาพเดิมและสั่งให้คงอาคารเดิมไว้ ใช้ `G003-choose-style.md` เลือกสไตล์ก่อน
แล้วค่อยใช้รายการอาคารในข้อ B โดยแนบภาพสไตล์ที่เลือก

## ผลตรวจ G001
- `G001-B1.jpg` กระท่อม: มุม 2:1 และแสงถูกต้อง ตัดพื้นหลังสะอาด ลองวางในเกมแล้วเข้ากับตาราง
  ต้องแก้: รายละเอียดเล็กเกินไปเมื่อย่อเหลือกว้างราว 128 px สีน้ำตาลกลืนกันทั้งหลัง ตอไม้ยื่นออกนอกฐาน
- `G001-A1.jpg` หมู่บ้าน: ใช้เป็นภาพบรรยากาศเท่านั้น ถนนโค้งและอาคารไม่ลงตาราง จึงตัดมาใช้ในเกมไม่ได้
- ต่อไปขอเป็นชิ้นเดี่ยวเสมอ ไม่ขอภาพทั้งหมู่บ้าน เกมเป็นคนประกอบฉากเอง

## A. ปรับสไตล์กระท่อม (แนบ G001-B1 ไปด้วย)
```text
Redesign the attached building as a finished in-game sprite for a 2D isometric city-building game, not an illustration. Keep the same building idea, the same camera angle and the same light direction.

The sprite will be shown only about 128 pixels wide on screen, so it must read instantly at that size:
- Big, simple, slightly chunky shapes. Slightly oversized roof, door, chimney and props.
- Far fewer and larger roof planks and wall logs. Remove small cracks, moss specks, nails and wood-grain lines.
- Clean flat colour areas with soft painted shading: one light tone, one mid tone, one shadow tone per material.
- Brighter, more saturated colours with strong contrast between parts: moss-green roof, warm honey-coloured log walls, light grey stone base and chimney.
- No black ink lines inside the building. Only a thin dark-brown outline around the outer silhouette.

Camera: fixed isometric, 2:1 diamond footprint, no perspective distortion. The footprint is a square of 2 x 2 tiles. The bottom corner of the diamond points straight down. Everything, including the chopping block, axe and log pile, must stay inside this diamond.
Light: soft daylight from the upper left.
Format: one single building, square image, centred, empty margin on every side, plain solid magenta (#FF00FF) background, no ground, no cast shadow, no smoke.
Do not include: people, text, logos, watermarks, grid lines or other buildings.
```

ได้แล้วส่งภาพให้ Claude ตรวจก่อน จึงค่อยทำ B

## B. อาคารที่เหลือ (แนบภาพ A ที่ผ่านแล้ว ส่งทีละหลังในแชตเดียวกัน)
แทนที่บรรทัด BUILDING ด้วยหนึ่งบรรทัดจากรายการ
```text
Using the attached sprite as the exact style reference (same camera, light, outline, level of detail and colour brightness), create a new in-game sprite.

BUILDING: <วางหนึ่งบรรทัดจากรายการด้านล่าง>

Everything must stay inside the diamond footprint. One single building, square image, centred, empty margin on every side, plain solid magenta (#FF00FF) background, no ground, no cast shadow, no smoke, no people, no text, no logos, no grid lines.
```
- `town hall, 3 x 3 tiles, two storeys, white plaster and timber, red tiled roof, small bell tower`
- `storehouse, 3 x 3 tiles, wide wooden barn, dark brown plank roof, big open doors, barrels and sacks`
- `quarry workshop, 2 x 2 tiles, grey stone walls, blue-grey slate roof, small wooden crane, cut stone blocks`
- `hunter's hut, 2 x 2 tiles, dark timber walls, dark purple-brown hide roof, drying rack with hides, bow on the wall`
- `wheat field, 3 x 3 tiles, no building, flat ripe golden wheat in neat rows, low wooden fence on the edges`

### บ้านเดี่ยว 4 แบบ (2 x 2 ช่อง ระบบสลับแบบให้เองเมื่อวาง)
- `cottage style 1, 2 x 2 tiles, one storey, cream plaster walls, golden thatched roof, small vegetable patch`
- `cottage style 2, 2 x 2 tiles, one storey, honey-coloured log walls, green mossy plank roof, stacked firewood`
- `cottage style 3, 2 x 2 tiles, one storey, light grey stone walls, blue-grey slate roof, small stone chimney`
- `cottage style 4, 2 x 2 tiles, one and a half storeys, white plaster with dark timber frame, red-brown tiled roof, flower boxes`

### บ้านใหญ่ 3 แบบ (4 x 4 ช่อง เกิดจากบ้านเดี่ยว 4 หลังติดกันเป็นสี่เหลี่ยม)
- `large family house, 4 x 4 tiles, two storeys, white plaster with dark timber frame, wide red tiled roof with dormer windows, small front yard`
- `craftsmen's longhouse around a small courtyard, 4 x 4 tiles, log walls, green plank roofs, well and workbench in the courtyard`
- `stone manor, 4 x 4 tiles, two storeys, light grey stone, blue-grey slate roof, one small round corner tower, tidy hedge garden`
