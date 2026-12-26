# G009: ภาพ Turnaround ของอาคาร (ใช้เป็นแบบปั้น 3D)

วิธีใช้: ส่งทีละหลัง แชตใหม่ต่อหนึ่งหลัง โดยวางข้อความ "ส่วนกลาง" แล้วต่อด้วยคำบรรยายของหลังนั้น
ไม่ต้องแนบภาพจากอนิเมะ เพราะต้องการอาคารที่ออกแบบใหม่
วางผลที่ `assets/incoming/` ชื่อ `G009-A.jpg`, `G009-B.jpg`, `G009-C.jpg`

## ส่วนกลาง (ใช้ทุกหลัง)
```text
Create one architectural turnaround sheet for modelling a building in a 3D city-building game. It must be an original design, not a copy of any building from an existing film, anime or game.

LAYOUT: wide 16:9 image, plain light grey background. Five views of the SAME building, all at the same scale, with clear space between them. Upper row, standing on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, with the front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations, like an architect's drawing. No perspective, no tilt, no visible top or side in a front view. Roof ridge, eaves, floor levels and wall heights line up exactly across the four upper views. The TOP view is a flat roof plan: it shows only the roof, the ridge line, the chimney and anything that sticks out beyond the walls, and it is exactly as wide as the FRONT view. The front and back have the same width. The two sides have the same width. Chimneys, doors, balconies and other features must be in matching positions in every view.

STYLE: grounded medieval fantasy, clean painted game concept art, warm cheerful colours, clear readable materials, slightly chunky proportions. Soft even light, no cast shadows on the ground.

DO NOT include: people, trees, ground scenery, text, labels, dimensions, logos or watermarks.

THE BUILDING:
```

## A: บ้านป่าหลังคามอส
```text
A small woodcutter family's forest cottage, one and a half storeys, square footprint. Warm brown timber frame with cream plaster on a low fieldstone base. One steep gabled roof of dark wooden shingles with patches of green moss, with the gable on the front and back. Front: arched plank door slightly left of centre, one small paned window, one window in the gable. Right side: two windows with wooden shutters. Back: a small lean-to firewood store. Left side: a fieldstone chimney running up the wall.
```

## B: ทาวน์เฮาส์สีสด
```text
A narrow three-storey merchant's townhouse with a shop on the ground floor, square footprint. Pale stone ground floor, upper floors of teal-green plaster with a warm brown timber frame, each upper floor jutting out slightly. The front gable has a gentle curved outline and a simple painted leaf ornament. Orange-brown clay tile roof. Front: a wide arched shop window with a wooden counter, a plank door beside it, two paned windows on each upper floor. Right side: one window on each upper floor. Back: a plain door and a small wooden balcony on the second floor. Left side: plain wall with one brick chimney.
```

## C: ศาลาตลาด
```text
An open-sided market hall, one storey, square footprint, no walls. Eight thick timber posts on stone feet: one at each corner and one in the middle of each side, joined by curved wooden braces. A broad four-sided hipped roof of orange-brown clay tiles, with a small round golden finial on top. Low stone floor one step high. Inside: a few wooden stalls with crates of vegetables, clay pots and barrels. A string of small coloured triangular flags hangs along the front eave only.
```

## ถ้าผลไม่ตรงกัน
```text
Keep the same building and style. Fix the consistency: all five views must show the same building at the same scale. The four side views stand on one ground line, with roof ridge, eaves and floor levels lined up. The top view looks straight down and matches the front view in width, ridge and chimney position. Flat orthographic views only, no perspective.
```

## เกณฑ์ตรวจ
- ครบสี่ด้านและด้านบน สัดส่วนและความสูงเท่ากัน ไม่มีมุมเอียง
- ปล่องไฟ ประตู ระเบียงอยู่ตำแหน่งที่สอดคล้องกัน (ด้านหลังจะกลับซ้ายขวากับด้านหน้า)
- ถ้าผิดเล็กน้อย ใช้ได้ Claude ยึดด้านหน้าเป็นหลักแล้วปรับด้านอื่นให้เข้ากัน
