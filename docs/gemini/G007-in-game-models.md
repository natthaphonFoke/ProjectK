# G007 โมเดลในเกม (ชุดที่ใช้อยู่)

ใช้แทน G001-G006 ทั้งหมด

ทิศทางจากเจ้าของโปรเจค: คน ฮีโร่ และอาคารต้องดูเป็นโมเดลในเกมเดียวกัน ไม่โดดจากกัน
ไม่ใช่ของเล่น กระดาษ เรซิน หรือตัวเหล็กวางถ่ายรูป ยังคงธีมแฟนตาซียุคกลาง ลงสีสวย และมีสภาพบาดเจ็บ

- ทุก prompt ใช้ย่อหน้า STYLE และ CAMERA ชุดเดียวกัน ห้ามแก้เฉพาะบางไฟล์
- ไม่มีฐานใต้เท้า วงแหวนสีบอกสายของฮีโร่ให้เกมวาดเอง

ลำดับ: เปิดแชตใหม่ ส่ง A ให้ Claude ตรวจก่อน ผ่านแล้วแนบภาพ A กับ B และ C จากนั้นแนบภาพ C กับ D และ E
บันทึกเป็น `assets/incoming/G007-A1.png` ไปเรื่อยๆ

**สถานะ: ข้อ A ผ่านแล้ว** ภาพอ้างอิงคือ `assets/incoming/G007-A1.jpg` ให้แนบภาพนี้กับ B และ C

## A. ชุดทดสอบ: อาคาร ต้นไม้ ชาวบ้าน และฮีโร่ในภาพเดียว
```text
Create one asset sheet for an original 2D isometric medieval fantasy city-building game. It shows five game assets that must look as if they were taken from the same game screen.

STYLE (identical for every object): in-game 3D models from a polished modern PC strategy RPG, as seen in actual gameplay. Stylised but believable, slightly chunky proportions, hand-painted textures on real 3D geometry, rich natural colours, soft ambient occlusion, warm sunlight from the upper left. People are living people with real skin, hair, cloth, leather and steel. Buildings are real, lived-in buildings of stone, plaster, timber and roof tiles. Everything belongs to the same medieval fantasy world and shares the same level of detail, colour palette and light.
NOT: physical toys, tabletop miniatures, figurines, statues, display bases, plastic, resin, clay, cardboard, paper craft, bare metal figures, photographs of models, flat drawings, black outlines.

ASSETS, all at the same scale so their sizes can be compared:
1. villager's house: stone ground floor, timber-framed cream plaster upper floor, steep terracotta tiled roof, warm light in the windows
2. woodcutter's hut: log walls, sage-green shingle roof, stacked logs
3. a tall pine tree
4. ordinary villager, a woodcutter: simple moss-green tunic, brown trousers, axe on the shoulder, relaxed stance, plain clothes in few colours
5. hero, a swordsman: midnight-blue travelling cloak, polished steel breastplate with gold trim, cream scarf, longsword, confident stance, richer colours and more detail than the villager, slightly taller
A person is about as tall as the house door. Nobody stands on a base or a disc.

CAMERA: fixed orthographic isometric game camera, about 30 degrees above, no perspective distortion. Building footprints are 2:1 diamonds with the bottom corner pointing straight down.
BACKGROUND: plain solid magenta (#FF00FF), no magenta reflections, no ground, no cast shadow on the background, no user interface, no text, no letters, no logos. All designs are original and not taken from any existing game, film or anime.

LAYOUT: well separated, not touching.
```

## B. อาคารเพิ่ม (แนบ A)
```text
Using the attached sheet as the exact style reference, create four more buildings for the same game.

STYLE (identical for every object): in-game 3D models from a polished modern PC strategy RPG, as seen in actual gameplay. Stylised but believable, slightly chunky proportions, hand-painted textures on real 3D geometry, rich natural colours, soft ambient occlusion, warm sunlight from the upper left. People are living people with real skin, hair, cloth, leather and steel. Buildings are real, lived-in buildings of stone, plaster, timber and roof tiles. Everything belongs to the same medieval fantasy world and shares the same level of detail, colour palette and light.
NOT: physical toys, tabletop miniatures, figurines, statues, display bases, plastic, resin, clay, cardboard, paper craft, bare metal figures, photographs of models, flat drawings, black outlines.

BUILDINGS, clearly different silhouettes, same scale:
1. town hall: broad stone hall, square bell tower, dark red roof, big arched double door, two plain banners
2. adventurers' tavern: wide two-storey inn, large sage-green roof, two chimneys, balcony, barrels, blank hanging sign
3. mage's tower: tall narrow round stone tower, pointed blue slate roof, outside spiral stairs, one softly glowing violet window
4. witch's house: narrow crooked house, bent pointed roof, hanging herbs, small cauldron outside, warm green lantern

CAMERA: fixed orthographic isometric game camera, about 30 degrees above, no perspective distortion. Building footprints are 2:1 diamonds with the bottom corner pointing straight down.
BACKGROUND: plain solid magenta (#FF00FF), no magenta reflections, no ground, no cast shadow on the background, no user interface, no text, no letters, no logos. All designs are original and not taken from any existing game, film or anime.

LAYOUT: 2 x 2 arrangement, well separated, not touching.
```

## F. อาคารที่เกมต้องใช้ตอนนี้ (แนบ A ส่งก่อน B)
```text
Using the attached sheet as the exact style reference, create five more buildings for the same game. Do not repeat the buildings in the sheet.

STYLE (identical for every object): in-game 3D models from a polished modern PC strategy RPG, as seen in actual gameplay. Stylised but believable, slightly chunky proportions, hand-painted textures on real 3D geometry, rich natural colours, soft ambient occlusion, warm sunlight from the upper left. People are living people with real skin, hair, cloth, leather and steel. Buildings are real, lived-in buildings of stone, plaster, timber and roof tiles. Everything belongs to the same medieval fantasy world and shares the same level of detail, colour palette and light.
NOT: physical toys, tabletop miniatures, figurines, statues, display bases, plastic, resin, clay, cardboard, paper craft, bare metal figures, photographs of models, flat drawings, black outlines.

BUILDINGS, clearly different silhouettes, same scale as the attached sheet:
1. town hall, one and a half times as wide as the villager's house: broad stone hall, square bell tower, dark red tiled roof, big arched double door, two plain banners
2. storehouse, same width as the town hall: long low timber barn on stone feet, wide open doors, barrels, crates and sacks
3. stonecutter's yard, same width as the villager's house: small open-sided stone shed, cut blocks, wooden crane
4. hunter's lodge, same width as the villager's house: dark timber cabin, steep thatched roof, drying hides, antlers over the door
5. villager's cottage: single-storey, round-cornered whitewashed walls, very thick golden thatched roof, small flower bed

CAMERA: fixed orthographic isometric game camera, about 30 degrees above, no perspective distortion. Building footprints are 2:1 diamonds with the bottom corner pointing straight down.
BACKGROUND: plain solid magenta (#FF00FF), no magenta reflections, no ground, no cast shadow on the background, no user interface, no text, no letters, no logos. All designs are original and not taken from any existing game, film or anime.

LAYOUT: one row, well separated, not touching, nothing cropped.
```

## C. ชาวบ้านและฮีโร่ (แนบ A)
```text
Using the attached sheet as the exact style reference, create a character line-up for the same game: four ordinary villagers and four heroes.

STYLE (identical for every object): in-game 3D models from a polished modern PC strategy RPG, as seen in actual gameplay. Stylised but believable, slightly chunky proportions, hand-painted textures on real 3D geometry, rich natural colours, soft ambient occlusion, warm sunlight from the upper left. People are living people with real skin, hair, cloth, leather and steel. Buildings are real, lived-in buildings of stone, plaster, timber and roof tiles. Everything belongs to the same medieval fantasy world and shares the same level of detail, colour palette and light.
NOT: physical toys, tabletop miniatures, figurines, statues, display bases, plastic, resin, clay, cardboard, paper craft, bare metal figures, photographs of models, flat drawings, black outlines.

TOP ROW, ordinary villagers: simple clothes in two or three soft earthy colours, relaxed poses, little decoration:
1. woodcutter, moss-green tunic, axe
2. miner, dusty blue tunic, leather apron, pickaxe
3. farmer, warm ochre dress, straw hat, sickle
4. hunter, russet hood, short bow
BOTTOM ROW, heroes: slightly taller, richer colours, layered costumes, steel and gold details, strong poses, instantly more important than the villagers:
1. axe champion, broad woman, forest-green coat, brown fur mantle, bronze shoulder plate, great axe, auburn braid
2. swordsman, midnight-blue cloak, steel breastplate, cream scarf, longsword
3. old mage, plum and ivory robes with gold embroidery, long silver beard, wooden staff with a small glowing amber crystal
4. witch, teal dress, wide-brimmed dark plum hat, copper hair, herb satchel, small lantern
Bold silhouettes, because they are shown very small. All turned to face the lower right. Nobody stands on a base or a disc.

CAMERA: fixed orthographic isometric game camera, about 30 degrees above, no perspective distortion. Building footprints are 2:1 diamonds with the bottom corner pointing straight down.
BACKGROUND: plain solid magenta (#FF00FF), no magenta reflections, no ground, no cast shadow on the background, no user interface, no text, no letters, no logos. All designs are original and not taken from any existing game, film or anime.

LAYOUT: two rows, evenly spaced, not touching.
```

## D. ก่อนและหลังต่อสู้ (แนบ C)
```text
Using the swordsman hero from the attached sheet, show that exact same game character in three conditions, side by side. Keep the face, hair, body, clothing design, colours, sword, scale, camera and light identical. Only the damage and the posture change.

STYLE (identical for every object): in-game 3D models from a polished modern PC strategy RPG, as seen in actual gameplay. Stylised but believable, slightly chunky proportions, hand-painted textures on real 3D geometry, rich natural colours, soft ambient occlusion, warm sunlight from the upper left. People are living people with real skin, hair, cloth, leather and steel. Buildings are real, lived-in buildings of stone, plaster, timber and roof tiles. Everything belongs to the same medieval fantasy world and shares the same level of detail, colour palette and light.
NOT: physical toys, tabletop miniatures, figurines, statues, display bases, plastic, resin, clay, cardboard, paper craft, bare metal figures, photographs of models, flat drawings, black outlines.

1. HEALTHY, before battle: clean, upright confident stance, sword ready.
2. WOUNDED: dust and mud, scratched breastplate, torn cloak edge, small cut on the cheek, a little blood on one sleeve, tired stance.
3. BADLY WOUNDED, after a hard battle: dented breastplate with deep blade marks, shredded cloak, chipped sword, blood on the forehead, arm and armour, rough bandage around the arm, leaning heavily on the sword but still determined.
Easy to tell apart when shown very small. Serious fantasy adventure tone: no exposed organs, no missing limbs.

CAMERA: fixed orthographic isometric game camera, about 30 degrees above, no perspective distortion. Building footprints are 2:1 diamonds with the bottom corner pointing straight down.
BACKGROUND: plain solid magenta (#FF00FF), no magenta reflections, no ground, no cast shadow on the background, no user interface, no text, no letters, no logos. All designs are original and not taken from any existing game, film or anime.

LAYOUT: one row of three, feet on the same line, not touching.
```

## E. ท่าแอคชั่น (แนบ C ลองคนตัดไม้ก่อน)
```text
Using the woodcutter villager from the attached sheet, create an animation sprite sheet of that exact same game character. Keep the face, body, clothes, colours, axe, size, camera and light identical in every frame. Only the pose changes.

STYLE (identical for every object): in-game 3D models from a polished modern PC strategy RPG, as seen in actual gameplay. Stylised but believable, slightly chunky proportions, hand-painted textures on real 3D geometry, rich natural colours, soft ambient occlusion, warm sunlight from the upper left. People are living people with real skin, hair, cloth, leather and steel. Buildings are real, lived-in buildings of stone, plaster, timber and roof tiles. Everything belongs to the same medieval fantasy world and shares the same level of detail, colour palette and light.
NOT: physical toys, tabletop miniatures, figurines, statues, display bases, plastic, resin, clay, cardboard, paper craft, bare metal figures, photographs of models, flat drawings, black outlines.

GRID: strictly 4 columns and 2 rows of equal cells, one figure centred in each cell, feet at the same height in every cell.
Row 1, walking to the lower right with the axe on the shoulder: (1) left foot forward, (2) feet passing, body slightly higher, (3) right foot forward, (4) feet passing, body slightly higher.
Row 2, chopping: (1) axe lifted to shoulder height, (2) axe raised high behind the head, body leaning back, (3) axe swung down in front, body leaning forward, (4) axe at the lowest point.
No motion blur, no wood chips, no grid lines, no numbers.

CAMERA: fixed orthographic isometric game camera, about 30 degrees above, no perspective distortion. Building footprints are 2:1 diamonds with the bottom corner pointing straight down.
BACKGROUND: plain solid magenta (#FF00FF), no magenta reflections, no ground, no cast shadow on the background, no user interface, no text, no letters, no logos. All designs are original and not taken from any existing game, film or anime.
```

ถ้าหน้าตาเปลี่ยนไปมาในแต่ละช่องของ E ให้ขอตัวละครกับแขนที่ถือเครื่องมือแยกชิ้น แล้วให้โค้ดหมุนแขน

## สภาพบาดเจ็บในเกม (ใช้ตอนทำขั้นที่ 3)
ปกติ: เลือดมากกว่า 60% / บาดเจ็บ: 25-60% / เจ็บหนัก: ต่ำกว่า 25% รักษาแล้วกลับเป็นปกติ
