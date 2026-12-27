#!/bin/bash
# สั่งฉากที่เปิดค้างไว้ (LIVE) ให้ถ่ายใหม่ด้วยโค้ดแสงล่าสุด
#   LIVE=/ที่/ไหนก็ได้/town VW="..." bash tools/shots/shot.sh town <โฟลเดอร์> &     เปิดค้างไว้หนึ่งครั้ง
#   bash tools/shots/ask.sh /ที่/ไหนก็ได้/town <โฟลเดอร์> "x,y,ระยะ,ก้ม,หมุน,ชั่วโมง,วัน;..."   แล้วสั่งกี่ครั้งก็ได้ ("quit" แทนโฟลเดอร์คือปิด)
[ "$2" = quit ] && { echo quit > "$1"; exit; }
mkdir -p "$2"; rm -f "$2"/[0-9].png "$1.done"
printf '%s\n%s\n' "$2" "$3" > "$1.new" && mv "$1.new" "$1"
for _ in $(seq 360); do [ -f "$1.done" ] && break; sleep 0.25; done
ls "$2"/[0-9].png
