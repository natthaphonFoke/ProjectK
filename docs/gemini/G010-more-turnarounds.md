# G010: Turnaround ของอาคารที่เหลือ

มีภาพมุมเฉียงแล้วใน `assets/incoming/G010-houses.jpg` (บ้าน 6 หลัง) และ `G010-landmarks.jpg` (อาคารใหญ่ 4 หลัง)
วิธีใช้: แชตใหม่ต่อหนึ่งหลัง แนบภาพที่ระบุ วางข้อความส่วนกลาง แล้วต่อด้วยบรรทัดของหลังนั้น
**ต้นไม้และของตกแต่งไม่ต้องทำ turnaround** Claude ปั้นจากภาพที่มีได้

## ส่วนกลาง
```text
Look at the attached sheet and take ONLY the one building described at the end. Draw an architectural turnaround sheet of that exact building for 3D modelling: same shape, materials, colours and hand-painted style.

LAYOUT: wide 16:9 image, plain light grey background. Five views at the same scale, clear space between them. Upper row on one ground line, in this order: FRONT, RIGHT SIDE, BACK, LEFT SIDE. Lower row, directly below the FRONT view: TOP, the roof seen from straight above, front of the building facing the bottom of the image.

VIEWS: flat orthographic elevations like an architect's drawing. No perspective, no tilt. Ridge, eaves and floor levels line up exactly across the upper row. Doors, windows, chimneys and balconies are in matching positions in every view. Invent simple, plausible walls for the sides the sheet does not show.

Draw the building only: no ground, plants, ivy, loose barrels, crates, furniture, people, text, labels or watermarks. Even light, no cast shadows on the ground.

THE BUILDING:
```

## ลำดับที่แนะนำ
| ไฟล์ผล | แนบ | บรรทัดของหลังนั้น |
|---|---|---|
| `G010-T1.jpg` | houses | `Bottom right: the timber-framed house with a red tiled roof, two dormers and an open arcade on wooden posts. The long arcade side is the FRONT.` |
| `G010-T2.jpg` | houses | `Bottom left: the forest cottage with two gables, a grey slate roof and a small raised porch between the gables. The porch side is the FRONT.` |
| `G010-T3.jpg` | houses | `Bottom middle: the old grey plaster house with a slate roof, a balcony and a stone archway. Repair the hole in the roof. The balcony side is the FRONT.` |
| `G010-T4.jpg` | landmarks | `Bottom right: the open market hall with a slate roof and timber posts. The long side is the FRONT. No stalls or goods.` |
| `G010-T5.jpg` | landmarks | `Bottom left: the inn with a round stone tower and a timber-framed wing. The side with the arched door is the FRONT. Leave out the raised terrace.` |
| `G010-T6.jpg` | landmarks | `Top right: the town gate with two towers and blue roofs. The side with the arch is the FRONT.` |
| `G010-T7.jpg` | landmarks | `Top left: the stone chapel with a bell tower. The long side with the tall windows is the FRONT. Replace every cross with a simple four-pointed star.` |
