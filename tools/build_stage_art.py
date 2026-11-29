"""무대 그림 원본(design/)에서 앱이 쓰는 고해상도 PNG를 만든다.

    .venv/bin/python tools/build_stage_art.py

그림은 모두 부드러운 일러스트다(픽셀 아트 아님). 원본은 처음에 패널용 픽셀 아트(design/stage-source)였고,
그것을 구도·포즈는 그대로 두고 매끈한 선으로 다시 그린 것(design/scenery-smooth, mascot, flowers/*-smooth)을 쓴다.

- 풍경: design/scenery-smooth/<계절>.png. 마젠타(#FF00FF) 캔버스 아래쪽 띠(가로:세로 = 1460:236)가 무대다.
  기준 무대(297×48pt)의 6배 = 1782×288로 만든다. 하늘 마젠타는 투명하게 바꾼다(하늘은 코드로 그린다).
- 다솜 시트: design/mascot/smooth-grid.png(시안 바탕, 5칸씩 3줄에 13포즈). 포즈마다 원본 픽셀 시트의 같은 포즈와
  발 높이·가로 가운데·키를 맞춰, 칸 231×192(기준 38.5×32의 6배) 13칸으로 만든다. 걷기 애니메이션이 흔들리지 않게 하려는 것이다.
- 들꽃: design/flowers/<계절>-smooth-sheet.png(시안 바탕 덤불 10개)를 하나씩 잘라
  img/flowers/<계절>-<n>.png와 크기 목록 flowers.js를 만든다. 봄·여름 들판에만 핀다.
"""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
SRC = os.path.join(ROOT, "design", "stage-source")
OUT = os.path.join(ROOT, "CampClock", "Resources", "stage", "img")

SEASONS = ("spring", "summer", "autumn", "winter")
SCENERY_SIZE = (1782, 288)   # 297×48의 6배. 비율 594:96과 같다
SCENERY_BAND = 236 / 730     # 다시 그린 캔버스에서 무대 띠가 차지하는 아래쪽 비율
FRAME_COUNT = 13
CELL_SIZE = (231, 192)       # 38.5×32의 6배
THRESHOLD = 22               # 원본 회색 바탕과의 색 차이
SKY = np.array([255.0, 0.0, 255.0])
SKY_DIST = 70                # 이보다 마젠타에 가까우면 하늘
# 하늘과 섞인 픽셀로 보는 마젠타 정도(min(R, B) - G). 봄 벚꽃의 분홍은 마젠타와 가까워 덜 공격적으로 뺀다.
BLEND = {"spring": 90}
BLEND_DEFAULT = 30


def bbox(mask):
    ys, xs = np.nonzero(mask)
    return ys.min(), ys.max() + 1, xs.min(), xs.max() + 1


def strip_box(a):
    """회색 바탕 위 가장 큰 덩어리(무대 띠)의 테두리 안쪽 상자 (left, top, right, bottom)."""
    h, w, _ = a.shape
    bg = np.median(np.array([a[2, 2], a[2, w - 3], a[h - 3, 2], a[h - 3, w - 3]]), axis=0)
    mask = np.abs(a - bg).max(axis=2) > THRESHOLD
    lab, n = ndimage.label(ndimage.binary_closing(mask, iterations=3))
    sizes = ndimage.sum(mask, lab, range(1, n + 1))
    y0, y1, x0, x1 = bbox(lab == int(np.argmax(sizes)) + 1)
    return x0 + 3, y0 + 3, x1 - 3, y1 - 3


def key_sky(rgb, blend):
    """마젠타 하늘을 투명하게 바꾼다. 하늘과 섞인 가장자리·가지 사이 픽셀은 마젠타를 덜어 내 반투명으로 둔다."""
    a = rgb.astype(float)
    dist = np.sqrt(((a - SKY) ** 2).sum(axis=2))
    score = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    sky = dist < SKY_DIST
    edge = ndimage.binary_dilation(sky, iterations=2) & ~sky
    mixed = ~sky & ((edge & (score > 70)) | (score > blend))
    alpha = np.where(sky, 0.0, 1.0)
    alpha[mixed] = np.clip(1 - score / 255, 0, 1)[mixed]
    unmixed = (a - (1 - alpha)[..., None] * SKY) / np.maximum(alpha, 1e-3)[..., None]
    a[mixed] = np.clip(unmixed[mixed], 0, 255)
    alpha[alpha < 0.15] = 0
    return Image.fromarray(np.dstack([a, alpha * 255]).astype(np.uint8))


def build_scenery():
    for season in SEASONS:
        im = Image.open(os.path.join(ROOT, "design", "scenery-smooth", season + ".png")).convert("RGB")
        band_h = round(im.height * SCENERY_BAND)
        a = np.asarray(im).astype(int)
        above = a[: im.height - band_h - 4]
        stray = (np.sqrt(((above - SKY) ** 2).sum(axis=2)) > SKY_DIST).mean()
        if stray > 0.002:
            print("  경고: %s 띠 위 하늘에 그림이 %.2f%% 있다" % (season, stray * 100))
        strip = im.crop((0, im.height - band_h, im.width, im.height))
        keyed = key_sky(np.asarray(strip), BLEND.get(season, BLEND_DEFAULT))
        # 투명 가장자리가 검게 번지지 않게 미리 곱한 알파로 줄인다
        out = keyed.convert("RGBa").resize(SCENERY_SIZE, Image.LANCZOS).convert("RGBA")
        out.save(os.path.join(OUT, "scenery-%s.png" % season), optimize=True)
        print("scenery-%s.png %dx%d (원본 띠 %dx%d)" % (season, *SCENERY_SIZE, strip.width, strip.height))


FLOWER_SEASONS = ("spring", "summer")
FLOWER_KEY = np.array([0.0, 255.0, 255.0])
FLOWER_SCALE = 6             # 기준(1 CSS px)의 6배 해상도로 저장한다
FLOWER_TALLEST = 10          # 가장 큰 덤불의 무대 높이(CSS px, 무대 높이 48 기준)


def key_cyan(rgb):
    """시안 바탕을 투명하게 바꾼다. 가장자리는 시안을 덜어 내 반투명으로 둔다."""
    a = rgb.astype(float)
    dist = np.sqrt(((a - FLOWER_KEY) ** 2).sum(axis=2))
    alpha = np.clip((dist - 70) / 80, 0, 1)
    unmixed = (a - (1 - alpha)[..., None] * FLOWER_KEY) / np.maximum(alpha, 1e-3)[..., None]
    a = np.where((alpha > 0)[..., None], np.clip(unmixed, 0, 255), 0)
    return np.dstack([a, alpha * 255]).astype(np.uint8)


def build_flowers():
    out_dir = os.path.join(OUT, "flowers")
    os.makedirs(out_dir, exist_ok=True)
    for f in os.listdir(out_dir):
        os.remove(os.path.join(out_dir, f))
    manifest = {}
    for season in FLOWER_SEASONS:
        rgba = key_cyan(np.asarray(Image.open(os.path.join(ROOT, "design", "flowers", season + "-smooth-sheet.png")).convert("RGB")))
        boxes = components(rgba, 2000)
        tallest = max(b[1] - b[0] for b in boxes)
        scale = FLOWER_TALLEST * FLOWER_SCALE / tallest
        items = []
        for k, (y0, y1, x0, x1, region) in enumerate(boxes, 1):
            crop = rgba[y0:y1, x0:x1].copy()
            crop[..., 3] = np.where(region[y0:y1, x0:x1], crop[..., 3], 0)  # 옆 덤불이 섞이지 않게
            im = Image.fromarray(crop)
            size = (max(1, round(im.width * scale)), max(1, round(im.height * scale)))
            im = im.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
            name = "%s-%d.png" % (season, k)
            im.save(os.path.join(out_dir, name), optimize=True)
            items.append({"src": "img/flowers/" + name,
                          "w": round(size[0] / FLOWER_SCALE, 2), "h": round(size[1] / FLOWER_SCALE, 2)})
        manifest[season] = items
        print("flowers %s: %d clumps" % (season, len(items)))
    with open(os.path.join(ROOT, "CampClock", "Resources", "stage", "flowers.js"), "w", encoding="utf-8") as f:
        f.write("// tools/build_stage_art.py가 만든다. 들꽃 덤불 그림과 무대 크기(CSS px, 무대 높이 48 기준)\n")
        f.write("window.STAGE_FLOWERS = " + json.dumps(manifest, ensure_ascii=False) + ";\n")


def components(rgba, min_pixels):
    """시안을 뺀 그림에서 떨어진 덩어리를 찾아 (위 줄부터, 왼쪽부터) 순서로 돌려준다."""
    solid = rgba[..., 3] > 40
    lab, n = ndimage.label(ndimage.binary_dilation(solid, iterations=12))
    found = []
    for i in range(1, n + 1):
        region = (lab == i) & solid
        if region.sum() < min_pixels:
            continue
        y0, y1, x0, x1 = bbox(region)
        found.append((y0, y1, x0, x1, lab == i))
    rows = sorted(found, key=lambda b: b[1])
    line, ordered = [], []
    for b in rows:  # 바닥 높이가 비슷한 것끼리 한 줄로 묶는다
        if line and b[1] - line[-1][1] > 60:
            ordered += sorted(line, key=lambda c: c[2]); line = []
        line.append(b)
    return ordered + sorted(line, key=lambda c: c[2])


def build_sheet():
    pixel = np.asarray(Image.open(os.path.join(SRC, "mascot-source.png")).convert("RGBA"))
    src_w = pixel.shape[1] // FRAME_COUNT
    src_h = pixel.shape[0]
    smooth = key_cyan(np.asarray(Image.open(os.path.join(ROOT, "design", "mascot", "smooth-grid.png")).convert("RGB")))
    poses = components(smooth, 3000)
    if len(poses) != FRAME_COUNT:
        raise SystemExit("다시 그린 다솜에서 포즈 %d개를 찾았습니다(13개여야 합니다)" % len(poses))
    k = CELL_SIZE[1] / src_h  # 원본 칸 → 결과 칸 배율
    sheet = Image.new("RGBa", (CELL_SIZE[0] * FRAME_COUNT, CELL_SIZE[1]))
    for f, (y0, y1, x0, x1, mask) in enumerate(poses):
        # 원본 픽셀 포즈의 자리(발 높이, 가로 가운데, 키)
        cell = pixel[:, f * src_w:(f + 1) * src_w, 3] > 40
        py0, py1, px0, px1 = bbox(cell)
        crop = smooth[y0:y1, x0:x1].copy()
        crop[..., 3] = np.where(mask[y0:y1, x0:x1], crop[..., 3], 0)
        pose = Image.fromarray(crop).convert("RGBa")
        scale = (py1 - py0) * k / pose.height
        size = (max(1, round(pose.width * scale)), max(1, round(pose.height * scale)))
        pose = pose.resize(size, Image.LANCZOS)
        cx = (px0 + px1) / 2 * k
        left = round(f * CELL_SIZE[0] + cx - size[0] / 2)
        top = round(py1 * k - size[1])
        layer = Image.new("RGBa", sheet.size)
        layer.paste(pose, (left, top))
        # 옆 칸으로 넘친 부분은 자른다
        layer = layer.crop((f * CELL_SIZE[0], 0, (f + 1) * CELL_SIZE[0], CELL_SIZE[1]))
        sheet.paste(layer, (f * CELL_SIZE[0], 0), layer)
    sheet.convert("RGBA").save(os.path.join(OUT, "sheet.png"), optimize=True)
    print("sheet.png %dx%d (다시 그린 포즈 13개)" % sheet.size)


if __name__ == "__main__":
    build_scenery()
    build_sheet()
    build_flowers()
