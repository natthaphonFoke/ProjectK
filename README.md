# ProjectK

เกมสร้างเมืองยุคกลางแฟนตาซีบน PC ชาวบ้านทุกคนมีนิสัย ความทรงจำ และเพื่อนของตัวเอง บางคนกลายเป็นฮีโร่ของเมือง
เริ่มจากศาลากลางกับคนไม่กี่คน โตเป็นเมือง เป็นนคร แล้วสร้างปราสาทให้สำเร็จ

## เปิดเล่น
1. ติดตั้ง Godot 4.8 (Standard)
2. ดึงงานล่าสุด

```bash
git pull
```

3. เปิด Godot กด Import เลือก `project.godot` แล้วกด F5

เมืองแรกมีการสอนทีละขั้นให้ ลืมปุ่มไหนกด F1 ในเกม

## ทำเป็นไฟล์ .exe
ใน Godot เปิด Project > Export เลือก Windows แล้วกด Export Project จะได้ `export/ProjectK.exe` ไฟล์เดียว เอาไปเปิดเครื่องอื่นได้
ครั้งแรก Godot จะขอโหลด export template ก่อน

## เอกสาร
- `docs/GAME_DESIGN.md` แบบเกมทั้งหมด
- `docs/TASKS.md` งานที่ทำแล้วและงานที่เหลือ
- `docs/HANDOFF.md` สถานะล่าสุดสำหรับคนที่มาทำต่อ
- `AGENTS.md` กติกาสำหรับ AI ที่มาช่วยทำ

## ทดสอบ

```bash
godot --headless --path . --script res://tests/run_tests.gd
```
