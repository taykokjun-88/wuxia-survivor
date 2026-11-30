#!/usr/bin/env python3
"""天赋界面职业皮肤导入：Gemini 交付的洋红(#FF00FF)底图 → 透明底 + 几何信息。
输入目录结构：<src>/<职业>/<职业>_{plaque_*,card_frame,screen_frame}.png；<src>/bg/bg_<职业>_<系>.jpg
输出：assets/ui/skin/<职业>/plaque_<状态>.png（缩到一半尺寸）、card_frame.png（缩到 128×171）、geom.json
      assets/ui/talent_bg/<职业>_<系>.jpg（1280×720，覆盖旧背景）
用法：python3 tools/import_talent_skin.py <src>"""
import json, pathlib, sys
from collections import deque
import numpy as np
from PIL import Image
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / 'assets/ui/skin'
SCHOOLS = ('fist', 'sword', 'blade', 'spear')
STATES = ('locked', 'open', 'ranked', 'maxed', 'cap', 'peak')


def key_magenta(im: Image.Image) -> Image.Image:
    """洋红底 → 透明。光晕是「前景 × α + 洋红 × (1-α)」的混合，按混合模型反推前景色，不会留下深色脏边。"""
    a = np.array(im.convert('RGB')).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.clip(np.minimum(r, b) - g, 0.0, 255.0)      # 洋红度：纯洋红 = 255，正常物体 ≈ 0
    alpha = np.clip(1.0 - m / 235.0, 0.0, 1.0)
    alpha = np.where(alpha < 0.06, 0.0, alpha)
    af = np.maximum(alpha, 0.06)
    mag = np.array([255.0, 0.0, 255.0], dtype=np.float32)
    fg = (a - (1.0 - alpha)[..., None] * mag) / af[..., None]
    fg = np.clip(fg, 0.0, 255.0)
    out = np.dstack([fg, alpha * 255.0]).astype(np.uint8)
    return Image.fromarray(out, 'RGBA')


def components(mask):
    H, W = mask.shape
    seen = np.zeros_like(mask, dtype=bool)
    comps = []
    for y0 in range(0, H):
        for x0 in range(0, W):
            if mask[y0, x0] and not seen[y0, x0]:
                dq = deque([(x0, y0)]); seen[y0, x0] = True; pts = []
                while dq:
                    x, y = dq.popleft(); pts.append((x, y))
                    for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                        if 0 <= nx < W and 0 <= ny < H and mask[ny, nx] and not seen[ny, nx]:
                            seen[ny, nx] = True; dq.append((nx, ny))
                comps.append(pts)
    return comps


def geometry(open_img: Image.Image):
    """从 open 状态量：主体包围盒、左端圆槽（被围住的透明洞）的圆心与半径。坐标 = 图片像素。"""
    rgba = np.array(key_magenta(open_img))
    a = rgba[..., 3] > 128
    ys, xs = np.where(a)
    bbox = [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())]
    H, W = a.shape
    hole = ~a
    outside = np.zeros_like(hole)
    dq = deque()
    for x in range(W):
        for y in (0, H - 1):
            if hole[y, x] and not outside[y, x]:
                outside[y, x] = True; dq.append((x, y))
    for y in range(H):
        for x in (0, W - 1):
            if hole[y, x] and not outside[y, x]:
                outside[y, x] = True; dq.append((x, y))
    while dq:
        x, y = dq.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < W and 0 <= ny < H and hole[ny, nx] and not outside[ny, nx]:
                outside[ny, nx] = True; dq.append((nx, ny))
    enclosed = hole & ~outside
    best = None
    for pts in components(enclosed):
        if len(pts) < 2000:
            continue
        xs_ = np.array([p[0] for p in pts]); ys_ = np.array([p[1] for p in pts])
        cx, cy = xs_.mean(), ys_.mean()
        w, h = xs_.max() - xs_.min(), ys_.max() - ys_.min()
        if cx > bbox[0] + (bbox[2] - bbox[0]) * 0.45 or abs(w - h) > 0.25 * max(w, h):
            continue                                   # 圆槽在左端，近似圆形；其他被围住的小空洞不要
        if best is None or len(pts) > best[0]:
            best = (len(pts), cx, cy, (len(pts) / np.pi) ** 0.5)
    if best is None:
        raise SystemExit('找不到圆槽')
    return {'bbox': bbox, 'cx': float(best[1]), 'cy': float(best[2]), 'r': float(best[3])}


def main():
    if len(sys.argv) < 2:
        print(__doc__); return 1
    src = pathlib.Path(sys.argv[1])
    for sc in SCHOOLS:
        d = OUT / sc
        d.mkdir(parents=True, exist_ok=True)
        g = geometry(Image.open(src / sc / f'{sc}_plaque_open.png'))
        keyed = {}
        for st in STATES:
            im = key_magenta(Image.open(src / sc / f'{sc}_plaque_{st}.png'))
            half = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
            half.save(d / f'plaque_{st}.png', optimize=True)
        cw, ch = Image.open(src / sc / f'{sc}_plaque_open.png').size
        geom = {'canvas': [cw // 2, ch // 2], 'scale_in': 0.5,
                'bbox': [v // 2 for v in g['bbox']], 'cx': g['cx'] / 2, 'cy': g['cy'] / 2, 'r': g['r'] / 2}
        json.dump(geom, open(d / 'geom.json', 'w'), indent=1)
        card = key_magenta(Image.open(src / sc / f'{sc}_card_frame.png')).resize((128, 171), Image.LANCZOS)
        card.save(d / 'card_frame.png', optimize=True)
        print(sc, 'socket', round(geom['cx']), round(geom['cy']), 'r', round(geom['r']), 'bbox', geom['bbox'])
    bgd = ROOT / 'assets/ui/talent_bg'
    n = 0
    for f in sorted((src / 'bg').glob('bg_*.jpg')):
        parts = f.stem.split('_')                       # bg_<职业>_<系>
        if len(parts) == 3 and parts[1] in SCHOOLS:
            Image.open(f).convert('RGB').resize((1280, 720), Image.LANCZOS).save(bgd / f'{parts[1]}_{parts[2]}.jpg', quality=84)
            n += 1
    print('背景', n, '张')
    return 0


if __name__ == '__main__':
    sys.exit(main())
