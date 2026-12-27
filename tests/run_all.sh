#!/bin/bash
# ชุดทดสอบทั้งหมด แบ่ง 16 ส่วน ทำพร้อมกัน 4 ส่วน ราว 2 นาที รันแบบเบื้องหลังถ้าคำสั่งถูกจำกัดเวลา เรื่องเดียวใช้: godot --headless --path . --script res://tests/run_tests.gd -- <คำในชื่อเทสต์>
cd "$(dirname "$0")/.." || exit 1
LOGS=$(mktemp -d)
seq 0 15 | xargs -P4 -I{} sh -c "timeout 100 godot --headless --path . --script res://tests/run_tests.gd -- {}/16 > $LOGS/{}.log 2>&1"
grep -hE "FAIL|SCRIPT ERROR|at: .*gd:" "$LOGS"/*.log | head -12
grep -hE "tests," "$LOGS"/*.log | awk '{t+=$1;c+=$3;f+=$5} END {print NR" parts (ต้องได้ 16), "t" tests, "c" checks, "f" failures"}'
rm -rf "$LOGS"
