# G006 มินิเอเจอร์ลงสี และสภาพบาดเจ็บ

**เลิกใช้แล้วทั้งไฟล์** ใช้ `G007-in-game-models.md` แทน

ใช้แทนข้อ A ของ G005 (อาคารยังใช้ G005 ข้อ B และท่าแอคชั่นยังใช้ G005 ข้อ C โดยแนบภาพจากไฟล์นี้)

ทิศทางจากเจ้าของโปรเจค: ตัวละครลงสีสวยแบบงานเพนต์มินิเอเจอร์ ไม่ใช่โลหะล้วน
ก่อนสู้กับหลังสู้ต้องต่างกัน เจ็บหนักแล้วเห็นเลือดและร่องรอยการต่อสู้

## ความต่างระหว่างชาวบ้านกับฮีโร่
| | ชาวบ้าน | ฮีโร่ |
|---|---|---|
| งานสี | สีด้าน 2-3 สี ลงเรียบๆ | ไล่สี ไฮไลต์ขอบ ทองและเหล็กเงา |
| รายละเอียด | เสื้อผ้าเรียบ เครื่องมือชิ้นเดียว | เกราะ ผ้าคลุม เครื่องประดับ ท่าทางเด่น |
| ฐาน | แผ่นไม้บาง | หินกลม ขอบสีตามสาย |
| ขนาด | ปกติ | ใหญ่กว่า 1.3 เท่า |

## สภาพตัวละคร
| สภาพ | เลือดที่เหลือ | หน้าตา |
|---|---|---|
| ปกติ | มากกว่า 60% | สะอาด สีครบ |
| บาดเจ็บ | 25-60% | ฝุ่น รอยขีดบนเกราะ ผ้าขาด เลือดเล็กน้อย |
| เจ็บหนัก | ต่ำกว่า 25% | เลือดบนหน้าและแขน เกราะบุบ ผ้าคลุมขาด ผ้าพันแผล ยืนพิงดาบ |

เกมจะใช้จริงในขั้นที่ 3 (การต่อสู้) รักษาแล้วกลับเป็นปกติ เสนอว่าฮีโร่ที่เคยเจ็บหนักอาจเหลือแผลเป็นถาวร (รอยืนยัน)

วิธีใช้: เปิดแชตใหม่ ส่ง A ถ้าชอบแล้วส่ง B ในแชตเดียวกัน
บันทึกเป็น `assets/incoming/G006-A1.png`, `G006-B1.png`

## A. ชาวบ้านและฮีโร่ลงสี
```text
A sheet of original hand-painted tabletop miniatures for a 2D isometric medieval fantasy city-building game. Realistic studio render of physical painted miniatures. Two rows on one image.

BOTTOM ROW, heroes, 4 figures, painted to competition display quality: rich harmonious colours, smooth blended layers, crisp edge highlights, dark washes in the recesses, expressive painted faces and eyes, gleaming painted steel and gold trim, detailed fabric and leather. Strong heroic poses. Each stands on a round sculpted stone base with one thin coloured ring on the rim:
1. axe champion: broad woman in a deep forest-green coat, brown fur mantle, bronze shoulder plate, great axe, auburn braid, red ring
2. swordsman: worn midnight-blue cloak, polished steel breastplate, cream scarf, longsword, blue ring
3. old mage: layered plum and ivory robes with gold embroidery, long silver beard, wooden staff with a small glowing amber crystal, violet ring
4. witch: teal dress, wide-brimmed dark plum hat with dried flowers, copper hair, herb satchel, small warm lantern, green ring

TOP ROW, ordinary villagers, 4 figures: the same miniature range but clearly humbler. Simple sculpts, relaxed poses, flat matte paint in two or three soft earthy colours, no metallic trim. About three quarters of the heroes' height. Each stands on a thin plain wooden disc:
1. woodcutter: moss-green tunic, brown trousers, axe
2. miner: dusty blue tunic, leather apron, pickaxe
3. farmer: warm ochre dress, straw hat, sickle
4. hunter: russet hood, tan tunic, short bow

Every figure has its own colour identity and a bold silhouette, because they will be shown very small. Natural varied skin and hair colours. All are original designs, not characters from any existing game, film, anime or miniature range.

View: the same fixed high isometric camera, about 30 degrees above, all figures turned to face the lower right.
Light: soft warm light from the upper left.
Background: plain solid magenta (#FF00FF), with no magenta reflections on the figures. Evenly spaced and not touching. No ground, no cast shadow on the background, no text, no letters, no logos.
```

## B. ฮีโร่คนเดียวใน 3 สภาพ (แนบภาพ A)
```text
Using the swordsman miniature from the attached sheet, show that exact same painted miniature in three conditions, side by side. Keep the face, hair, body, clothing design, colours, sword, base, scale, camera angle and light identical. Only the damage and the posture change.

1. HEALTHY, before battle: clean paint, upright confident stance, sword ready.
2. WOUNDED: dust and mud on boots and cloak, scratches across the breastplate, torn cloak edge, a small cut on the cheek, a little blood on one sleeve, slightly tired stance.
3. BADLY WOUNDED, after a hard battle: dented breastplate with deep blade marks, shredded cloak, chipped sword, blood on the forehead, arm and armour, a rough bandage around the arm, leaning heavily on the sword but still determined.

The three conditions must be easy to tell apart when shown very small, through posture, the shape of the cloak and visible dark-red areas. Serious fantasy adventure tone: no exposed organs, no missing limbs.

Layout: one row of three, evenly spaced, not touching, bases on the same line. Background: plain solid magenta (#FF00FF). No ground, no blood on the background, no cast shadow on the background, no text, no numbers, no logos.
```
