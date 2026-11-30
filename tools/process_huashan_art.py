#!/usr/bin/env python3
"""第 6 关「华山之巅」正式美术导入（Gemini 交付 29 张，见 docs/redraw/redraw_23_huashan.md）。
用法：python3 tools/process_huashan_art.py <解压目录>   （目录里有 01_banner_and_portraits / 02_ground_and_props / 03_boss_sprites）
  - 横幅 / 立绘 → assets/maps/huashan/
  - 地面瓦片 4 张 → assets/maps/huashan/ground_0..3.png（256×256）
  - 场景物件 14 张 → 去白底，assets/maps/huashan/props/<id>.png + meta.json
  - 宗师行走图（16:9，一排 4 帧）→ 切帧、脚底对齐、256×256 条带 → assets/enemies/hs_1..4.png、hs_mystic.png，登记 assets/enemies/meta.json"""
import importlib.util, json, pathlib, shutil, sys
import numpy as np
from PIL import Image
ROOT = pathlib.Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location('imp_t', ROOT / 'tools/import_talent_icons.py')
imp = importlib.util.module_from_spec(spec); spec.loader.exec_module(imp)
MAP = ROOT / 'assets/maps/huashan'
PROPS = ['stele', 'lantern', 'pine', 'sword_rock', 'bell', 'incense', 'drum', 'banner', 'stone_lion', 'tripod', 'rock_spire', 'bamboo', 'plum', 'cloud']
PROP_W = {'cloud': 0.35, 'rock_spire': 0.8, 'pine': 1.0, 'plum': 0.9, 'bamboo': 0.9}
PROP_SCALE = 0.62            # 物件在世界里的显示大小 = 贴图 × 0.62
CELL, FOOT, FIG_H = 256, 16, 190


def tight(im: Image.Image, pad: int = 2) -> Image.Image:
    a = im.getchannel('A').point(lambda v: 255 if v > 12 else 0)
    bb = a.getbbox()
    if bb is None:
        return im
    l, t, r, b = bb
    return im.crop((max(0, l - pad), max(0, t - pad), min(im.width, r + pad), min(im.height, b + pad)))


def split_frames(rgba: Image.Image, n: int = 4):
    a = np.array(rgba.getchannel('A')) > 20
    cols = a.any(axis=0)
    runs, start = [], None
    for x, v in enumerate(cols):
        if v and start is None:
            start = x
        if not v and start is not None:
            runs.append([start, x - 1]); start = None
    if start is not None:
        runs.append([start, len(cols) - 1])
    runs = [r for r in runs if r[1] - r[0] > 6]
    if len(runs) < n:                                 # 帧与帧相连：在等分线附近找投影最小的列来切
        cnt = a.sum(axis=0)
        x0 = int(np.argmax(cols)); x1 = len(cols) - 1 - int(np.argmax(cols[::-1]))
        w = x1 - x0 + 1
        cuts = [x0]
        for k in range(1, n):
            c = x0 + int(w * k / n); lo = max(cuts[-1] + 20, c - int(w * 0.1)); hi = min(x1 - 20, c + int(w * 0.1))
            cuts.append(lo + int(np.argmin(cnt[lo:hi + 1])))
        cuts.append(x1 + 1)
        return [rgba.crop((cuts[i], 0, cuts[i + 1], rgba.height)) for i in range(n)]
    while len(runs) > n:                              # 武器等分离部件造成多余的段：合并间隙最小的相邻两段
        gaps = [runs[i + 1][0] - runs[i][1] for i in range(len(runs) - 1)]
        i = int(np.argmin(gaps))
        runs[i] = [runs[i][0], runs[i + 1][1]]
        del runs[i + 1]
    return [rgba.crop((r[0], 0, r[1] + 1, rgba.height)) for r in runs]


def strip_from_walk(src: pathlib.Path, dst: pathlib.Path):
    keyed = imp.key_out_white(Image.open(src).convert('RGB'), thr=238)
    arr = np.array(keyed)
    white = (arr[..., 0] >= 244) & (arr[..., 1] >= 244) & (arr[..., 2] >= 244)       # 腿间等被围住的白底
    arr[white, 3] = 0
    rows = (arr[..., 3] > 20).sum(axis=1)
    for y in [y for y in np.where(rows > arr.shape[1] * 0.3)[0] if y > arr.shape[0] * 0.88]:                                   # 贯穿整张图的地面线
        arr[max(0, y - 4):y + 5, :, 3] = 0
    keyed = Image.fromarray(arr, 'RGBA')
    frames = [tight(f) for f in split_frames(keyed)]
    hs = sorted(f.height for f in frames)
    s = FIG_H / float(hs[len(hs) // 2])                 # 以中位身高为准的统一缩放
    wmax = max(f.width for f in frames) * s
    if wmax > CELL - 8:
        s *= (CELL - 8) / wmax
    out = Image.new('RGBA', (CELL * 4, CELL), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        g = f.resize((max(1, int(f.width * s)), max(1, int(f.height * s))), Image.LANCZOS)
        ga = np.array(g)
        for yy in range(ga.shape[0] - 1, ga.shape[0] - 14, -1):                       # 去掉脚下残留的地面线
            if (ga[yy, :, 3] > 10).sum() > ga.shape[1] * 0.6:
                ga[yy, :, 3] = 0
        g = tight(Image.fromarray(ga, 'RGBA'))
        x = i * CELL + (CELL - g.width) // 2
        y = CELL - FOOT - g.height                        # 脚底对齐同一条线
        out.alpha_composite(g, (x, max(0, y)))
    out.save(dst, optimize=True)
    return s, int(np.median([f.height * s for f in frames]))


def main():
    if len(sys.argv) < 2:
        print(__doc__); return 1
    src = pathlib.Path(sys.argv[1])
    MAP.mkdir(parents=True, exist_ok=True)
    (MAP / 'props').mkdir(exist_ok=True)
    bp = src / '01_banner_and_portraits'
    shutil.copy(bp / 'stage_banner.jpg', MAP / 'stage_banner.jpg')
    for n in ('portrait_hs_1', 'portrait_hs_2', 'portrait_hs_3', 'portrait_hs_4', 'portrait_mystic'):
        Image.open(bp / f'{n}.png').convert('RGB').save(MAP / f'{n}.png', optimize=True)
    gp = src / '02_ground_and_props'
    for i in range(4):
        Image.open(gp / f'tile_ground_{i + 1}.jpg').convert('RGB').resize((256, 256), Image.LANCZOS).save(MAP / f'ground_{i}.png', optimize=True)
    meta = {}
    for pid in PROPS:
        im = imp.key_out_white(Image.open(gp / f'prop_{pid}.png').convert('RGB'), thr=236)
        pa = np.array(im)
        pa[(pa[..., 0] >= 242) & (pa[..., 1] >= 242) & (pa[..., 2] >= 242), 3] = 0      # 框架里被围住的白底
        im = tight(Image.fromarray(pa, 'RGBA'))
        im.save(MAP / 'props' / f'{pid}.png', optimize=True)
        meta[pid] = {'file': f'{pid}.png', 'w': int(im.width * PROP_SCALE), 'h': int(im.height * PROP_SCALE)}
    json.dump(meta, open(MAP / 'props' / 'meta.json', 'w'), indent=1)
    print('物件权重建议：', json.dumps({k: PROP_W.get(k, 1.0) for k in PROPS}, ensure_ascii=False))
    em_path = ROOT / 'assets/enemies/meta.json'
    em = json.load(open(em_path))
    for key, fn in (('hs_1', 'hs_1_walk.jpg'), ('hs_2', 'hs_2_walk.jpg'), ('hs_3', 'hs_3_walk.jpg'), ('hs_4', 'hs_4_walk.jpg'), ('hs_mystic', 'mystic_walk.jpg')):
        s, fig = strip_from_walk(src / '03_boss_sprites' / fn, ROOT / 'assets/enemies' / f'{key}.png')
        fh = 150.0 if key != 'hs_mystic' else 140.0
        em[key] = {'file': f'{key}.png', 'frames': 4, 'fps': 6.0, 'w': CELL, 'h': CELL, 'scale': round(fh / fig, 4), 'foot': FOOT, 'fh': fh}
        print(key, 'figure px', fig, 'world scale', em[key]['scale'])
    json.dump(em, open(em_path, 'w'), ensure_ascii=False, indent=1)
    return 0


if __name__ == '__main__':
    sys.exit(main())
