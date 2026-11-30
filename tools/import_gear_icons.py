#!/usr/bin/env python3
"""把 Gemini 交付的装备图标（白底，256px）处理成游戏用图：白底 → 透明、裁成正方形、128×128。
  A 批 传说武器：<职业>_w11~w14.png  → assets/icons/<职业>_weapons/w11~w14.png
  B 批 防具饰品：<职业>_<部位>_<序号>.png → assets/icons/gear_items/<职业>_<部位>_<序号>.png
  C 批 普通武器：<职业>_w1~w10.png → assets/icons/<职业>_weapons/w1~w10.png（覆盖旧图）
  D 批 九式 / 轻功：<id>.png（zong、po_*  → assets/icons/shi/；dash、feiyan、tashue、yufeng、lingshe、youlong、suodi → assets/icons/qinggong/）
用法：python3 tools/import_gear_icons.py <目录> [<目录> ...]（目录里放 png，A / B 批都行，按文件名自动分流）"""
import importlib.util, pathlib, re, sys
ROOT = pathlib.Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location('imp_talent', ROOT / 'tools/import_talent_icons.py')
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
SC = ('fist', 'sword', 'blade', 'spear')
SLOTS = ('coat', 'pants', 'boots', 'charm')
RE_A = re.compile(r'^(fist|sword|blade|spear)_w(1[1-4])$')
RE_C = re.compile(r'^(fist|sword|blade|spear)_w(10|[1-9])$')
SHI = {'zong', 'po_jian', 'po_dao', 'po_qiang', 'po_bian', 'po_suo', 'po_zhang', 'po_arrow', 'po_qi'}
QG = {'dash', 'feiyan', 'tashue', 'yufeng', 'lingshe', 'youlong', 'suodi'}
RE_B = re.compile(r'^(fist|sword|blade|spear)_(coat|pants|boots|charm)_(10|[1-9])$')


def main():
    if len(sys.argv) < 2:
        print(__doc__); return 1
    done = {'A': 0, 'B': 0, 'C': 0, 'D': 0}
    skipped = []
    for d in sys.argv[1:]:
        for f in sorted(pathlib.Path(d).rglob('*.png')):
            a, b, c = RE_A.match(f.stem), RE_B.match(f.stem), RE_C.match(f.stem)
            if f.stem in SHI or f.stem in QG:
                out = ROOT / 'assets/icons' / ('shi' if f.stem in SHI else 'qinggong') / f'{f.stem}.png'
                kind = 'D'
            elif c:
                out = ROOT / f'assets/icons/{c.group(1)}_weapons' / f'w{c.group(2)}.png'
                kind = 'C'
            elif a:
                out = ROOT / f'assets/icons/{a.group(1)}_weapons' / f'w{a.group(2)}.png'
                kind = 'A'
            elif b:
                out = ROOT / 'assets/icons/gear_items' / f'{f.stem}.png'
                kind = 'B'
            else:
                skipped.append(f.name); continue
            out.parent.mkdir(parents=True, exist_ok=True)
            if m.process(f, out):
                done[kind] += 1
            else:
                skipped.append(f.name)
    print(f"A 批 {done['A']} / 16，B 批 {done['B']} / 160，C 批（普通武器）{done['C']} / 40，D 批（九式 + 轻功）{done['D']} / 16；跳过 {len(skipped)}：{skipped[:10]}")
    return 0


if __name__ == '__main__':
    sys.exit(main())
