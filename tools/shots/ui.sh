#!/bin/bash
# ถ่ายหน้าจอ UI จากเกมจริง: bash tools/shots/ui.sh <โฟลเดอร์> <หน้า,หน้า,หน้า> [ขนาดจอ]     POOR=1 คือของไม่พอ
# หน้า: book1 book2 (หมวดของสมุดก่อสร้าง) place (กำลังวาง) plot (การ์ดโรง) buy folk hall market strike zone book3 (เศรษฐกิจ T164 T167) yards yards2 stalls (คนในลาน T169 สั่งเดี่ยว) trees trees2 (อาคารทับต้นไม้ T171 สั่งเดี่ยว) tall tall2 (ต้นไม้เทียบบ้าน T172 สั่งเดี่ยว) wild (พุ่มไม้ T173) soil soil_near soil_old soil_near_old (พื้นละเอียด T174 เทียบแบบเดิม สั่งเดี่ยว) desk (หน้าต่างหลายบาน สั่งเดี่ยว) help town settings none
cd "$(dirname "$0")/../.." || exit 1
mkdir -p "$1"; SIZE=${3:-1600x900}
OUT=$(realpath "$1") PAGES=$2 timeout 110 xvfb-run -a -s "-screen 0 ${SIZE}x24" godot --path . --audio-driver Dummy --rendering-driver opengl3 \
	--fixed-fps 60 --resolution "$SIZE" --script res://tools/shots/ui.gd 2>&1 | grep -E "^shot|^steep|^ERROR cannot|SCRIPT|at:.*gd:" | head -20
