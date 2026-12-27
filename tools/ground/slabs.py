"""แยกแผ่นหินทีละแผ่นจาก assets/ground/paving.jpg ให้ shader รู้ว่าจุดไหนอยู่แผ่นไหน
ขอบลานจึงจบที่หินเต็มแผ่น ไม่มีแผ่นที่ถูกตัดครึ่ง

    python tools/ground/slabs.py [ภาพตรวจ.png]

ต้องมี opencv numpy scipy ผังหินในภาพซ้ำทุก 512 จุด ผลคือ assets/ground/paving_slabs.png:
r g ทางไปกลางแผ่น (0.5 คือศูนย์ เต็มค่าคือ REACH จุด)  b ระยะถึงขอบแผ่น เต็มค่าคือ DEEP จุด  a เลขประจำแผ่น 0.5-1
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage as nd

N = 512
REACH = 96.0
DEEP = 32.0
# หินสีส้มสีใกล้เคียงทรายในร่อง จึงบอกตำแหน่งเอง: x y รัศมี
ORANGE = [(184, 186, 42), (396, 20, 46), (102, 437, 36)]
FOLDER = Path(__file__).resolve().parents[2] / "assets/ground"

paint = cv2.imread(str(FOLDER / "paving.jpg"))
wide = cv2.cvtColor(cv2.GaussianBlur(np.tile(paint, (3, 3, 1)), (0, 0), 1.2), cv2.COLOR_BGR2HSV)
hue, full, bright = np.moveaxis(wide[2 * N:4 * N, 2 * N:4 * N].astype(np.float32), 2, 0)
gap = ((hue > 28) & (hue < 70) & (full > 90)) | ((hue > 14) & (hue < 28) & (full > 88)) | (bright < 112)
gap = np.mean([gap[:N, :N], gap[N:, :N], gap[:N, N:], gap[N:, N:]], axis=0) > 0.45
yy, xx = np.mgrid[0:N, 0:N]
for x, y, r in ORANGE:
    away = np.hypot((xx - x + N / 2) % N - N / 2, (yy - y + N / 2) % N - N / 2)
    gap &= away > r
gap = np.tile(gap, (3, 3)).astype(np.uint8)
gap = cv2.morphologyEx(gap, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
inner = cv2.distanceTransform(1 - gap, cv2.DIST_L2, 5)
stones, count = nd.label(inner > 3.0)
sizes = np.bincount(stones.ravel())
stones[sizes[stones] < 60] = 0
near = nd.distance_transform_edt(stones == 0, return_distances=False, return_indices=True)
stones = stones[near[0], near[1]]
part = stones[N:2 * N, N:2 * N]
ids = np.unique(part)
middles = np.array(nd.center_of_mass(np.ones_like(stones), stones, ids))
row = np.searchsorted(ids, part)
away_y = middles[row, 0] - (yy + N)
away_x = middles[row, 1] - (xx + N)
rim = np.zeros(stones.shape, bool)
rim[:-1] |= stones[:-1] != stones[1:]
rim[:, :-1] |= stones[:, :-1] != stones[:, 1:]
depth = nd.distance_transform_edt(~rim)[N:2 * N, N:2 * N]
assert max(abs(away_x).max(), abs(away_y).max()) < REACH, (abs(away_x).max(), abs(away_y).max())
# เส้นแบ่งผืนที่ไม่ผ่านกลางแผ่นไหนเลย ใช้เป็น SLAB_SEAM ใน ground.gdshader เลขสุ่มของแผ่นจึงนิ่ง
seam = []
for axis in (1, 0):
    lined = np.sort(np.unique((middles[:, axis] % N).round(1)))
    gaps = np.diff(np.append(lined, lined[0] + N))
    best = gaps.argmax()
    seam.append(((lined[best] + gaps[best] / 2) % N) / N)
    print("seam", round(seam[-1], 4), "clear of", gaps[best] / 2)
# แผ่นที่คร่อมขอบผืนมีสองชิ้นในผืนเดียว ต้องได้เลขเดียวกัน
whole = {}
for spot in middles:
    key = tuple((spot % N).round().astype(int) % N)
    whole.setdefault(key, len(whole))
order = np.random.RandomState(4).permutation(len(whole)) * 127 // len(whole)
number = np.array([128 + order[whole[tuple((spot % N).round().astype(int) % N)]] for spot in middles])
code = np.stack([depth / DEEP * 255, 127.5 + away_y / REACH * 127.5, 127.5 + away_x / REACH * 127.5, number[row]], -1)
cv2.imwrite(str(FOLDER / "paving_slabs.png"), np.clip(code.round(), 0, 255).astype(np.uint8))
print("stones", len(whole))
if len(sys.argv) > 1:
    colors = np.random.RandomState(1).randint(60, 255, (stones.max() + 1, 3))
    cv2.imwrite(sys.argv[1], np.hstack([colors[part] * (depth > 3)[..., None], paint[:N, :N]]).astype(np.uint8))
