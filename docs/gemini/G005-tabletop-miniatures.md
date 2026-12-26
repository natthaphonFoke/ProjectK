# G005 โลกบนโต๊ะเกม: มินิเอเจอร์และฉากจำลอง

**เลิกใช้แล้วทั้งไฟล์** ใช้ `G007-in-game-models.md` แทน

**ข้อ A และแนวคิดไม้กับโลหะเลิกใช้แล้ว** ให้ใช้ `G006-painted-miniatures.md` แทน ข้อ B และ C ยังใช้อยู่

ทิศทางจากเจ้าของโปรเจค: ฮีโร่เป็นมินิเอเจอร์โลหะ ชาวบ้านเด่นน้อยกว่า เมืองแนวเกมสวมบทบาทบนโต๊ะ
ภาพอ้างอิงที่เจ้าของโปรเจคส่งมาใช้ดูวัสดุและอารมณ์เท่านั้น ห้ามลอกตัวละครในภาพ
ห้ามใช้ชื่อ โลโก้ หรือมอนสเตอร์เฉพาะของ Dungeons & Dragons

## แนวคิด (Claude เสนอ รอยืนยัน)
| ระดับ | วัสดุ | ฐาน |
|---|---|---|
| ชาวบ้าน | ไม้แกะเรียบๆ ย้อมสีเสื้อจางๆ ถือเครื่องมือชิ้นเดียว | แผ่นไม้บาง |
| ผู้ชำนาญ (ทักษะ 7 ขึ้นไป) | ไม้แกะเดิม เครื่องมือเป็นทองแดง | แผ่นไม้ขอบทองแดง |
| ฮีโร่ | โลหะหล่อ รายละเอียดเต็ม ตัวใหญ่กว่าราว 1.3 เท่า | ฐานหินกลม ขอบสีตามสาย |

ตอนชาวบ้านกลายเป็นฮีโร่ ตัวไม้เปลี่ยนเป็นโลหะ เห็นการเติบโตด้วยตา
ตัวละครต้องมีท่าแอคชั่นจริง (เจ้าของโปรเจคกำหนด) ทำแบบสต็อปโมชัน ใช้ภาพ 4 เฟรมต่อท่า
จังหวะสะดุดนิดๆ เข้ากับมินิเอเจอร์ และช่วยกลบความต่างเล็กน้อยระหว่างเฟรม

วิธีใช้: เปิดแชตใหม่ ส่ง A และ B ในแชตเดียวกัน บันทึกเป็น `assets/incoming/G005-A1.png`, `G005-B1.png`

## A. ชาวบ้านไม้เทียบกับฮีโร่โลหะ
```text
A product-style sheet of original tabletop miniatures for a 2D isometric medieval fantasy city-building game. Realistic studio render of physical miniatures. Two rows on one image so the two kinds can be compared.

TOP ROW, ordinary villagers, 4 figures: simple hand-carved wooden figurines. Smooth pale limewood, soft rounded shapes, minimal faces, very little detail, clothes tinted with thin faded matte stain in one muted colour each. Each stands on a thin plain wooden disc and holds one simple tool:
1. woodcutter with an axe, faded green tunic
2. miner with a pickaxe, faded grey-blue tunic
3. farmer with a sickle and straw hat, faded ochre tunic
4. hunter with a short bow, faded brown hood

BOTTOM ROW, heroes, 4 figures: highly detailed cast-metal miniatures in aged pewter and dark silver with bright polished edges. About 1.3 times taller than the villagers, strong heroic poses, rich layered costume detail. Each stands on a round sculpted stone base whose rim has one thin coloured enamel ring:
1. axe champion, a former woodcutter in fur and light armour with a great axe, red ring
2. swordsman in a worn travelling cloak with a longsword, blue ring
3. old mage in layered robes with a tall wooden staff and a small glowing crystal, violet ring
4. witch with a wide-brimmed hat, a satchel of herbs and a small lantern, green ring

The heroes must clearly look more important than the villagers. Keep silhouettes bold and readable, because they will be shown very small. All are original designs, not characters from any existing game, film, anime or miniature range.

View: every figure seen from the same fixed high isometric camera, about 30 degrees above, turned to face the lower right.
Light: soft warm light from the upper left, bright enough to read the dark metal clearly.
Background: plain solid magenta (#FF00FF), with no magenta reflections on the metal. Figures evenly spaced and not touching. No shelves, no ground, no cast shadow on the background, no text, no letters, no logos.
```

## B. อาคารแบบฉากจำลองบนโต๊ะเกม
```text
A sheet of four original tabletop terrain models for the same medieval fantasy game: hand-painted resin and wood scenery pieces, as used on a fantasy role-playing table. Realistic studio render of physical models, not a drawing.

Look: detailed but solid and chunky, visible stone blocks, timber beams and roof tiles at an exaggerated scale, painted with dry-brushed highlights and dark washes in the recesses. Warm lantern-yellow light in the windows. Adventurous old frontier-town feeling. Matte paint, clearly less shiny than metal.

The four models must have clearly different silhouettes:
1. villager's house: stone ground floor, timber-framed upper floor that overhangs, steep crooked terracotta roof
2. adventurers' tavern: wide two-storey inn, large sage-green roof with two chimneys, balcony, barrels, blank hanging sign
3. mage's tower: tall narrow round stone tower, pointed blue slate roof, outside spiral stairs, glowing violet window
4. town hall: broad stone hall with a square clock-less bell tower, dark red roof, big arched double door, two plain banners

Each model stands on a thin square base, which appears as a 2:1 diamond with its bottom corner pointing straight down. Everything stays inside that base.
View: the same fixed orthographic isometric camera for all four. Light: soft warm light from the upper left.
Layout: 2 x 2 arrangement, same scale, well separated. Background: plain solid magenta (#FF00FF). No ground, no cast shadow on the background, no people, no text, no letters, no logos.
```

## C. ท่าแอคชั่น (หลังได้ A แล้ว ลองคนตัดไม้คนเดียวก่อน)
แนบภาพ A ไปด้วย รอบนี้ตั้งใจให้ตัวละครเหมือนเดิม
```text
Using the painted woodcutter villager miniature from the attached sheet, create an animation sprite sheet of that exact same figurine. Keep the face, body proportions, clothes, colours, axe, wooden disc, size, camera angle and light identical in every frame. Only the arms, legs, torso lean and axe move, like a stop-motion puppet.

Layout: a strict grid of 4 columns and 2 rows, equal cells, one figure centred in each cell, the wooden disc at exactly the same place in every cell.
Row 1, walking to the lower right with the axe resting on the shoulder: (1) left foot forward, (2) feet passing, body slightly higher, (3) right foot forward, (4) feet passing, body slightly higher.
Row 2, chopping: (1) axe lifted to shoulder height, (2) axe raised high behind the head, body leaning back, (3) axe swung down in front, body leaning forward, (4) axe at the lowest point, body still leaning forward.

Background: plain solid magenta (#FF00FF). No motion blur, no wood chips, no ground, no cast shadow on the background, no grid lines, no text, no numbers, no logos.
```
ถ้าหน้าตาหรือขนาดเปลี่ยนไปมาในแต่ละช่อง ให้ใช้แผนสำรอง: ขอภาพตัวละครกับแขนที่ถือเครื่องมือแยกชิ้น
แล้วให้โค้ดหมุนแขนเหมือนที่ตัวชั่วคราวใน `view/villager_view.gd` ทำอยู่

## ตรวจเมื่อได้ภาพ
- ย่อชาวบ้านเหลือสูง 28 px และฮีโร่ 40 px แล้วยังแยกออกจากกันและจากพื้นหญ้าได้
- อาคารไม่แย่งความเด่นจากฮีโร่
