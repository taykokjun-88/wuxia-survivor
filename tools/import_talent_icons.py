#!/usr/bin/env python3
"""把 Gemini 交付的天赋图标（白底大图，文件名 <node_id>.png）处理成游戏用的小图：
白底 → 透明（只抠与边缘连通的白色，图标内部的白不动）→ 裁到主体 → 补成正方形 → 缩到 128×128 → assets/icons/talents/<node_id>.png
用法：python3 tools/import_talent_icons.py <源目录> [--check]   （--check 只检查文件名是否都是有效的节点 id，不写文件）"""
import json, pathlib, sys
from collections import deque
from PIL import Image
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / 'assets/icons/talents'
SIZE = 128


def valid_ids():
    d = json.load(open(ROOT / 'data/talent_trees.json', encoding='utf-8'))
    ids = set()
    for sc in d.values():
        for b in sc['branches'].values():
            for n in b['nodes']:
                ids.add(n['id'])
        ids.add(sc['ji']['id'])
    return ids


def key_out_white(im, thr=236):
    """从四周向内填充：与边缘相连、且接近纯白的像素变透明；边缘一圈半透明过渡。"""
    im = im.convert('RGBA')
    w, h = im.size
    px = im.load()
    def is_bg(x, y):
        r, g, b, a = px[x, y]
        return r >= thr and g >= thr and b >= thr
    seen = bytearray(w * h)
    dq = deque()
    for x in range(w):
        for y in (0, h - 1):
            if is_bg(x, y) and not seen[y * w + x]:
                seen[y * w + x] = 1; dq.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if is_bg(x, y) and not seen[y * w + x]:
                seen[y * w + x] = 1; dq.append((x, y))
    while dq:
        x, y = dq.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and is_bg(nx, ny):
                seen[ny * w + nx] = 1; dq.append((nx, ny))
    for y in range(h):
        for x in range(w):
            if seen[y * w + x]:
                r, g, b, a = px[x, y]
                px[x, y] = (r, g, b, 0)
    # 边缘羽化：贴着背景的前景像素，按离白的程度给半透明，去掉白色毛边
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if seen[y * w + x]:
                continue
            if seen[y * w + x - 1] or seen[y * w + x + 1] or seen[(y - 1) * w + x] or seen[(y + 1) * w + x]:
                r, g, b, a = px[x, y]
                m = min(r, g, b)
                if m > 200:
                    a2 = int(255 * max(0.0, (255 - m) / 55.0))
                    px[x, y] = (r, g, b, a2)
    return im


def process(src, dst):
    im = key_out_white(Image.open(src))
    bbox = im.getchannel('A').point(lambda v: 255 if v > 12 else 0).getbbox()
    if bbox is None:
        return False
    l, t, r, b = bbox
    side = max(r - l, b - t)
    pad = int(side * 0.04)
    side += pad * 2
    cx, cy = (l + r) // 2, (t + b) // 2
    box = (cx - side // 2, cy - side // 2, cx - side // 2 + side, cy - side // 2 + side)
    canvas = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    canvas.paste(im.crop(box), (0, 0))
    canvas = canvas.resize((SIZE, SIZE), Image.LANCZOS)
    canvas.save(dst, optimize=True)
    return True


def main():
    if len(sys.argv) < 2:
        print(__doc__); return 1
    src = pathlib.Path(sys.argv[1])
    check = '--check' in sys.argv
    ids = valid_ids()
    files = sorted(src.glob('*.png'))
    bad = [f.name for f in files if f.stem not in ids]
    missing = sorted(ids - {f.stem for f in files})
    print(f"源文件 {len(files)} 个；有效节点 id {len(ids)} 个；无效文件名 {len(bad)}；缺 {len(missing)}")
    if bad: print("无效文件名:", bad[:20])
    if missing: print("缺少:", missing[:30], '...' if len(missing) > 30 else '')
    if check:
        return 0
    OUT.mkdir(parents=True, exist_ok=True)
    ok = 0
    for f in files:
        if f.stem in ids and process(f, OUT / f.name):
            ok += 1
    print(f"已处理 {ok} 个 → {OUT}")
    return 0


if __name__ == '__main__':
    sys.exit(main())
