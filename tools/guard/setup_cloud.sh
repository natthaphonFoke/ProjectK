#!/bin/bash
# เตรียมเครื่องบนคลาวด์ (Antigravity โหมด Remote, Linux) รันครั้งเดียวต่อหนึ่งแชต เพราะทุกแชตได้เครื่องใหม่
#   bash tools/guard/setup_cloud.sh
# ได้คำสั่ง godot, model-python (มีตัวปั้นโมเดล bpy) และ xvfb-run (จอจำลองสำหรับถ่ายภาพ) ไม่แตะไฟล์ในโปรเจค
set -e
HOME_DIR="$HOME/.projectk"; BIN="$HOME/.local/bin"; mkdir -p "$HOME_DIR" "$BIN"; export PATH="$BIN:$PATH"
AS_ROOT=""; [ "$(id -u)" = 0 ] || AS_ROOT="sudo"
if ! command -v xvfb-run >/dev/null || ! ldconfig -p | grep -q libXrender || ! command -v unzip >/dev/null; then
	$AS_ROOT apt-get update -qq || true
	$AS_ROOT apt-get install -y -qq xvfb xauth unzip curl libgl1 libegl1 libxrender1 libxi6 libxkbcommon0 libsm6 libxext6 libxfixes3 libxxf86vm1 libfontconfig1 >/dev/null
fi
if ! godot --version 2>/dev/null | grep -q '^4\.8\.'; then
	curl -fsSL -o "$HOME_DIR/godot.zip" https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
	unzip -qo "$HOME_DIR/godot.zip" -d "$HOME_DIR"; rm "$HOME_DIR/godot.zip"
	ln -sf "$HOME_DIR/Godot_v4.8-stable_linux.x86_64" "$BIN/godot"
fi
if ! "$BIN/model-python" -c 'import bpy' 2>/dev/null; then
	command -v uv >/dev/null || python3 -m pip install -q --user uv 2>/dev/null || python3 -m pip install -q --user --break-system-packages uv
	uv venv -q --clear --python 3.13 "$HOME_DIR/py"
	uv pip install -q --python "$HOME_DIR/py/bin/python" bpy==5.3.1
	printf '#!/bin/bash\nexec "%s" "$@"\n' "$HOME_DIR/py/bin/python" > "$BIN/model-python"; chmod +x "$BIN/model-python"
fi
cd "$(dirname "$0")/../.."
godot --headless --path . --import >/dev/null 2>&1 || true
echo "godot $(godot --version)"
model-python -c 'import bpy; print("ตัวปั้นโมเดล", bpy.app.version_string)'
echo "พร้อมแล้ว ถ้าเรียก godot หรือ model-python ไม่เจอ ให้รัน: export PATH=\"$BIN:\$PATH\""
