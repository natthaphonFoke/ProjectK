#!/bin/bash
# ถ่ายภาพฉากจริงของเกม 3D ลงโฟลเดอร์ที่บอก เป็น 0.png 1.png ... (ลบภาพเก่าในโฟลเดอร์นั้นก่อน)
#   VW="x,y,ระยะ,ก้ม,หมุน,ชั่วโมง;..." bash tools/shots/shot.sh town|island <โฟลเดอร์>
# town แผนที่จริงที่สร้างเมืองแล้ว x,y เป็นช่อง หรือใช้ชื่อจุด fire stairs peak fall ramp knoll แทน x,y ได้
# island ฉากเกาะริมน้ำ (T077) x,y นับจากมุมของฉาก
# BIGSHOT=1 ได้ 1920x1080 / DAY=3 ใบไม้ผลิ 8 ใบไม้ร่วง 11 หนาว (เฉพาะ town) / ครั้งละไม่เกิน 2 มุม รันสองคำสั่งพร้อมกันได้
# LIVE=<ไฟล์> เปิดฉากค้างไว้แล้วสั่งถ่ายใหม่ได้เรื่อยๆ (ดู ask.sh)
cd "$(dirname "$0")/../.." || exit 1
export OUT="$2"; mkdir -p "$OUT"; rm -f "$OUT"/[0-9].png
WILD=1 PLAZA=${PLAZA-1} timeout $([ -n "$LIVE" ] && echo 7200 || echo 110) xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy --rendering-driver opengl3 --fixed-fps 60 \
	--script "res://tools/shots/$1.gd" 2>&1 | grep --line-buffered -E "SCRIPT|SHADER|ERROR|gdshader" | sed -u 8q
ls "$OUT"/[0-9].png
