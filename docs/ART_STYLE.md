# สไตล์ภาพของ ProjectK

เจ้าของกำหนดคำเหล่านี้ (28 ธันวาคม 2026) ทุก AI อ่านก่อนออกแบบ ปั้นโมเดล ทำภาพ หรือเขียน prompt ภาพ ห้ามเดาสไตล์เอง ถ้าของที่ทำไม่เข้ากับคำในตารางให้แก้ของ ไม่ใช่แก้ตาราง

## คำหลัก
| หมวด | คำที่ใช้ |
|---|---|
| สไตล์ภาพหลัก | Stylized Painterly 3D, Hand-painted, Watercolor & Gouache, Storybook Illustration, Cozy Indie Art, NPR (Non-Photorealistic Rendering) |
| มุมมองและฉาก | Isometric Diorama, Miniature Town, Tabletop Scale, Orthographic View |
| สถาปัตยกรรม | Whimsical Medieval European, Half-Timbered / Tudor Houses, Fairy-tale Stone Castle, Overgrown Ivy & Moss |
| โทนสีและแสง | Muted Pastel Palette, Soft Daylight, Warm-Cool Color Harmony, Ghibli-inspired Palette, Atmospheric Mist |
| เทคนิคและเอฟเฟกต์ | Brushstroke Shader, Impressionistic Foliage, Painterly Post-processing, Stylized Turquoise Water |

## แปลว่าอะไรในเกมเรา
ส่วนนี้ Claude ตีความจากคำข้างบนและเกมที่มีอยู่ เจ้าของแก้ได้
- **ภาพหลัก:** เหมือนภาพประกอบนิทานที่ระบายด้วยมือ เห็นรอยพู่กัน ขอบมน ไม่ใช้ภาพถ่ายผิววัสดุ ไม่มันเงาแบบพลาสติก
- **มุมมอง:** เมืองจิ๋วบนโต๊ะ มองเฉียงจากบน หลังคากับเงาร่างจึงสำคัญสุด ภาพอ้างอิงใหม่ให้ขอแบบ Orthographic กล้องในเกมใช้มุมแคบที่ให้ความรู้สึกใกล้กันอยู่แล้ว ไม่ต้องเปลี่ยน
- **สถาปัตยกรรม:** ยุโรปยุคกลางแบบนิทาน โย้นิดๆ โครงไม้กับปูนครีม ฐานหิน หลังคาชัน เถาวัลย์และมอสพองาม
- **หลังคาต้องไม่ซ้ำ (เจ้าของสั่ง 31 ธ.ค.):** มองจากบนเห็นหลังคาก่อน อาคารที่อยู่ในชุดเดียวกันต้องต่างกันทั้งรูปทรง ความสูง และสี ส่วนใหญ่ให้เตี้ย มีหลังแคบสูงแหลมแซมไม่กี่หลัง ห้ามใช้จั่วชันแบบเดียวทั้งชุด
- **หมู่บ้านเดียวใช้ชุดเดียว (เจ้าของสั่ง 31 ธ.ค. คิวข้อ 026 แทนคำสั่งหลังคาตามละแวก):** บ้านเลเวล 2 ของผู้เล่นเป็นบ้านยุคกลางโลกเวทมนตร์ ผนังปูนขาวโครงไม้ ฐานหิน หลังคากระเบื้องส้มอิฐ มี 8 แบบที่เจ้าของเลือกเอง (`HomeBuilder.WOODEN`, `WOODEN_UP`) **ทุกอย่างต้องตั้งตรง ห้ามผนัง ปล่องไฟ หรือยอดหลังคาเอียง** ห้ามบ้านทรงยาวสมมาตรหน้าต่างเรียงแถว (เจ้าของว่าเหมือนโรงเรียน) อาคารทำงานเลเวล 2 เป็นผนังไม้ หลังคาแผ่นไม้หลากสี ต่างกันที่รูปทรงและของประจำอาคาร จั่วไม่สูงชัน แบบฟาง ไม้ทาสีฟ้า หญ้า และหินชนวน ห้ามลบ เก็บไว้ใน `themes.glb` ให้หมู่บ้านอื่น หมู่บ้านละแบบ
- **รอบบ้านเหลือแค่ตัวบ้าน (เจ้าของสั่ง 31 ธ.ค.):** ห้ามมีสวน ต้นไม้ พุ่มไม้ กอหญ้า รั้ว กำแพง ของวาง ราวผ้า หรือลานแต่งที่ขึ้นเองรอบบ้าน (`Town.has_plain_homes`) ยกเว้นลานกองไฟและของที่ผู้เล่นวางเอง
- **ต้นไม้ พุ่ม ฟาง ขนแกะ:** ห้ามใช้ก้อนทรงกลมเหลี่ยมทึบ ใช้แต้มกลมที่หันหาคนดู (`facing_dab`) แบบเดียวกับต้นไม้ในเกม
- **สีและแสง:** พาสเทลหม่น แดดนุ่มสีอุ่น เงาสีเย็น หมอกบางไกลๆ สีจัดใช้เฉพาะจุดเล็ก เช่น ดอกไม้และธง
- **เทคนิค:** พุ่มไม้เป็นแต้มพู่กันไม่ใช่ใบละใบ น้ำสีเทอร์ควอยซ์ใส shader ทั้งหมดอยู่ที่ `view3d/painted/` ใช้ของเดิม ไม่สร้างแนวใหม่
- ใช้คำเหล่านี้เป็นแรงบันดาลใจ ห้ามลอกตัวละคร ฉาก หรือโลโก้จากผลงานใด

## ประโยคพร้อมใช้ใน prompt ภาพ
```text
Stylized painterly 3D, hand-painted watercolor and gouache, storybook illustration, cozy indie art, non-photorealistic. Isometric diorama, miniature town, tabletop scale, orthographic view. Whimsical medieval European, half-timbered houses, overgrown ivy and moss. Muted pastel palette, soft daylight, warm-cool color harmony, light atmospheric mist. Visible brushstrokes, impressionistic foliage, stylized turquoise water.
```
เติมสิ่งที่อยากได้ไว้หน้าประโยคนี้ ของที่ไม่มีน้ำหรือเถาวัลย์ให้ตัดคำนั้นออก
