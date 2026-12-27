"""แปลงภาพสามชั้นจาก render_pictures.gd เป็นลายเส้นหมึกลงสีน้ำ ให้เข้าชุดกับภาพของเจ้าของ (assets/incoming/G013-*.webp)
รัน: python tools/ui/ink.py <โฟลเดอร์ภาพสามชั้น> <โฟลเดอร์ผล> [ขนาดภาพ]"""
import glob, os, sys
from concurrent.futures import ProcessPoolExecutor
import cv2
import numpy as np

SOURCE, TARGET = sys.argv[1], sys.argv[2]
SIZE = int(sys.argv[3]) if len(sys.argv) > 3 else 256
INK = np.array([0.20, 0.15, 0.12], np.float32)      # น้ำตาลเข้มแบบเส้นในภาพต้นแบบ
PAPER = np.array([0.96, 0.93, 0.86], np.float32)


def read(name, layer):
    im = cv2.imread(f'{SOURCE}/{name}_{layer}.png', cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    return im[..., 2::-1], im[..., 3]


def noise(shape, cell, seed):
    rng = np.random.default_rng(seed)
    h, w = shape
    return cv2.resize(rng.random((h // cell + 2, w // cell + 2)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC)


def step(img, d=1):
    """ความต่างกับจุดข้างๆ ทั้งแนวนอนและแนวตั้ง"""
    a = np.abs(img - np.roll(img, d, 0)); b = np.abs(img - np.roll(img, d, 1))
    return np.maximum(a, b)


def draw(name):
    color, alpha = read(name, 'color')
    normal, _ = read(name, 'normal')
    deep, _ = read(name, 'depth')
    shape = alpha.shape
    solid = (alpha > 0.5).astype(np.float32)
    # สีน้ำ: รวมสีเป็นก้อน ลดความสด อุ่นขึ้น แล้วให้หมึกสีจางเข้มไม่เท่ากัน
    flat = cv2.bilateralFilter(color, 9, 0.12, 6)
    flat = cv2.bilateralFilter(flat, 9, 0.10, 6)
    flat = np.power(np.clip(flat, 0, 1), 0.80)
    grey = flat @ np.array([0.3, 0.59, 0.11], np.float32)
    flat = grey[..., None] + (flat - grey[..., None]) * 0.70
    flat = flat * np.array([1.02, 0.985, 0.93], np.float32) * 0.90 + PAPER * 0.085
    wash = noise(shape, 70, 1) * 0.6 + noise(shape, 22, 2) * 0.4
    grain = noise(shape, 2, 3)
    flat *= (0.93 + wash * 0.15 + (grain - 0.5) * 0.05)[..., None]
    # เส้นหมึก: เส้นหนาที่ขอบนอกและที่ของบังกัน เส้นบางที่รอยพับและลายผิว
    far = np.round(deep[..., 1] * 30 - deep[..., 0]) + deep[..., 0]
    far = np.where(solid > 0, far * 2, 60)
    jump = (step(far) > 0.16).astype(np.float32)
    fold = (step(normal).max(-1) > 0.16).astype(np.float32)
    tone = step(cv2.GaussianBlur(color, (0, 0), 1.1)).max(-1)
    tone = np.clip((tone - 0.045) * 9, 0, 1)
    rim = step(solid)
    jump = cv2.dilate(jump, np.ones((3, 3)))
    rim = cv2.dilate(rim, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (6, 6)))
    line = np.maximum.reduce([rim * 0.95, jump * 0.72, fold * 0.46, tone * 0.30])
    line = cv2.GaussianBlur(line, (0, 0), 0.9)
    line = np.clip(line * (0.78 + noise(shape, 34, 4) * 0.5), 0, 0.94)
    # มือสั่นนิดๆ ให้เส้นไม่ตรงเป็นไม้บรรทัด
    ys, xs = np.mgrid[0:shape[0], 0:shape[1]].astype(np.float32)
    dx = (noise(shape, 40, 5) - 0.5) * 5; dy = (noise(shape, 40, 6) - 0.5) * 5
    cover = np.maximum(cv2.GaussianBlur(solid, (0, 0), 0.8), np.clip(line * 1.2, 0, 1) * (rim > 0))
    paint = flat * (1 - line[..., None]) + INK * line[..., None]
    paint = np.where(solid[..., None] > 0, paint, INK)
    full = np.dstack([paint * cover[..., None], cover])
    full = cv2.remap(full, xs + dx, ys + dy, cv2.INTER_LINEAR)
    full = cv2.resize(full, (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    cover = full[..., 3:]
    paint = np.where(cover > 0.003, full[..., :3] / np.maximum(cover, 0.003), 0)
    out = (np.clip(np.dstack([paint[..., ::-1], cover]), 0, 1) * 255).round().astype(np.uint8)
    cv2.imwrite(f'{TARGET}/{name.lower()}.png', out)
    return name


if __name__ == '__main__':
    os.makedirs(TARGET, exist_ok=True)
    cv2.setNumThreads(1)
    names = sorted(os.path.basename(p)[:-10] for p in glob.glob(f'{SOURCE}/*_color.png'))
    with ProcessPoolExecutor(min(4, os.cpu_count())) as pool:
        print(len(list(pool.map(draw, names))), 'pictures')
