"""เหรียญสามระดับของ SimpleTown (T164): ย้อมภาพเหรียญเดิม coin.png เป็นทอง เงิน ทองแดง ภาพเดิมไม่ถูกแก้
ใช้: python3 tools/ui/coins.py แล้ว godot --headless --path . --import
"""
import colorsys
from pathlib import Path

from PIL import Image

FOLDER = Path(__file__).resolve().parents[2] / "assets" / "ui" / "pictures"
# (สีหลัก, ความสดเทียบของเดิม, ความสว่างเทียบของเดิม) None คือสีเดิม
KINDS = {"coin_gold": None, "coin_silver": (0.60, 0.18, 0.93), "coin_copper": (0.055, 0.98, 0.84)}

coin = Image.open(FOLDER / "coin.png").convert("RGBA")
for name, look in KINDS.items():
    made = coin.copy()
    if look:
        hue, strength, light = look
        pixels = made.load()
        for y in range(made.height):
            for x in range(made.width):
                r, g, b, a = pixels[x, y]
                _, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                # ส่วนขาวและเงาที่แทบไม่มีสีคงเดิม
                pixels[x, y] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(hue, min(s * strength, 1), min(v * light, 1))) + (a,)
    made.save(FOLDER / f"{name}.png")
