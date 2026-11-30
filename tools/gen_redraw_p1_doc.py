#!/usr/bin/env python3
"""生成 docs/redraw/redraw_22_icons_p1.md：普通武器 40 + 九式 9 + 轻功 7 = 56 张图标的 Gemini 提示词。"""
import json, pathlib
ROOT = pathlib.Path(__file__).resolve().parent.parent
d = json.load(open(ROOT / 'data/game_data.json', encoding='utf-8'))
W = d['gear']['slots'][0]['items_by_school']
SN = {'fist': '武者（拳套 / 指虎 / 护腕）', 'sword': '剑客（剑）', 'blade': '刀客（刀）', 'spear': '杨家将（枪 / 棍 / 杖）'}
COL = {'fist': '金色 / 青绿', 'sword': '冰蓝 / 银白', 'blade': '橙红 / 暗铁', 'spear': '银白 / 赤缨红'}
CUE = {
 '铁指套': '朴素的四环铁指套，磨损的灰铁', '龙纹拳套': '黑皮革拳套，手背有简洁龙纹', '裂石护腕': '岩石质感的护腕，带细裂纹',
 '断岳手甲': '厚重的铁手甲，指节处突起', '镇岳铁环': '粗重的镇岳铁环，沉稳厚实', '霜髓寒掌': '浅蓝色寒霜手套，淡淡冰晶',
 '煌日护掌': '金红色的护掌，掌背一轮红日纹', '崩岳指虎': '青铜色的指虎，棱角分明', '撼岳臂铠': '厚重的臂铠，肩到腕整块护甲', '漩涡拳套': '拳套上有旋转的漩涡纹，内力流转的感觉',
 '青锋剑': '普通的青色钢剑，直剑', '龙泉剑': '修长的名剑，剑身带细微龙纹', '松纹剑': '剑身有松树纹理的剑', '梅花剑': '护手呈梅花形的剑',
 '沉渊重剑': '宽厚沉重的黑色重剑', '紫藤软剑': '紫色藤蔓缠绕的软剑，微弯', '灵虺剑': '蛇形蜿蜒剑身的绿色剑', '素竹玉剑': '白玉与青竹质感的剑',
 '兰溪细剑': '细长的淡蓝色细剑，剑格如兰花', '断云剑': '剑身像云被劈开的断口，云气缭绕',
 '百炼柳叶刀': '百炼钢柳叶形弯刀，朴素锋利', '鬼头大环刀': '刀背有数枚大铁环、刀头鬼面', '黑煞雁翎刀': '黑色的雁翎形长刀', '精钢破甲刀': '厚背精钢刀，刀尖尖锐',
 '长短子母刀': '一长一短两把刀并列成对', '寒霜锯齿刀': '冰蓝色锯齿刃的刀', '炽火宝刀': '刀身有红色火纹的宝刀', '朱砂魔刀': '朱红色魔刀，刀身暗红纹路',
 '朔北寒鸦刀': '漆黑刀身、刀柄有乌鸦羽饰', '斩蛟宝刀': '巨大的斩蛟宝刀，刀身蓝绿水纹与浪花',
 '梅花枪': '枪头呈梅花五瓣的红缨枪', '点钢枪': '朴素的点钢长枪，细枪头', '白蜡杆': '白蜡木长杆枪，枪头小巧', '丈八蛇矛': '蛇形蜿蜒枪头的丈八长矛',
 '哨棒': '朴素的木制短哨棒', '齐眉棍': '长直的木棍，两端包铁', '禅杖': '僧人的禅杖，杖头有金属环', '方天画戟': '方天画戟，枪头两侧有月牙小枝', '混铁棍': '粗黑铁棍，有节', '龙胆亮银枪': '银亮的长枪，枪头龙形装饰',
}
TIER = lambda i: ('普通', '朴素，灰白金属 / 皮革 / 木质，无光效，像最普通的兵器') if i < 3 else (('特别', '做工精良，带一点点绿色点缀（边饰或宝石），无光晕') if i < 6 else (('稀有', '精致，带一点点紫色点缀和很淡的紫色微光') if i < 9 else ('传说', '华丽：金色光晕和能量粒子，与已交付的传说武器同一档次')))
SHI = [('zong', '总纲变', '一柄居中的长剑，周围九颗星点环绕，统领全局的感觉'), ('po_jian', '分锋变', '一柄剑分裂成多柄剑向外齐射'), ('po_dao', '贯甲变', '剑锋刺穿一块厚重的盔甲'),
 ('po_qiang', '掠空变', '剑化作一道划过天空的长长流光'), ('po_bian', '折锋变', '剑气在敌人之间折射弹跳，带转折的光线'), ('po_suo', '滞步变', '地面冰封住的脚印，冰晶缠住脚步'),
 ('po_zhang', '震浪变', '剑气落地爆开一圈圈冲击波'), ('po_arrow', '落矢变', '剑光斩落数支飞来的箭矢'), ('po_qi', '化劲变', '剑锋击碎一层气罡护盾，真气化为流光')]
QG = [('dash', '冲刺', '一道向前的速度残影和气流'), ('feiyan', '掠瓦穿檐', '燕子般轻盈跃过屋檐瓦片的剪影，两段位移的残影'), ('tashue', '履雪无踪', '雪地上渐渐消失的脚印，人影隐去'),
 ('yufeng', '乘风掠影', '借风而行的残影，风纹环绕'), ('lingshe', '游蛇巧步', '灵动蜿蜒的小蛇游走闪避的姿态【隐藏绝学】'), ('youlong', '游龙戏凤', '游龙与凤凰缠绕飞舞，华丽金色光【终极进阶，要有传说感】'),
 ('suodi', '缩步移形', '地面被缩短、人影瞬移的空间扭曲感【隐藏绝学】')]
L = []
L.append('''# 重置画面计划书 22（给 Gemini）：普通武器 40 + 九式 9 + 轻功 7 = 56 张图标

> **背景**：新的传说武器 / 防具 / 天赋图标都是「无底板、带光效」的精致风格，旧的普通武器、九式、轻功图标（深色方形底板、画风偏平、部分像素风）放在一起不协调。这一批把它们**按新风格重画**。
> **完成后**：每张 PNG 缩放到 **256×256**（LANCZOS，保持 RGBA，不改文件名），**打成 zip** 发给我（武器每职业一个 zip，九式 + 轻功一个 zip）。

## 一、统一规格
- **方形 1:1**，主体居中，**四周留 ≥12% 空白**（游戏里会缩到 40~64 像素显示）。
- **背景纯白 `#FFFFFF`**（我自动抠透明）；**只画物品本体**，不要边框、底板、文字、数字、水印、手和人物。
- **缩到 48px 仍要一眼认出**：主体大、轮廓清晰、颜色鲜明。
- 画风：二次元精致 RO 风格的发光物品图标，**与已交付的传说武器、防具、天赋图标同一系列**（可以参考 `assets/icons/<职业>_weapons/w11~w14.png`、`assets/icons/gear_items/`）。
- 斜 45° 摆放（武器从左下指向右上）。

## 二、A 批：普通武器 40 张（每职业 10 把）
**品级要看得出差别**（和传说武器拉开档次）：
- w 前 3 把「普通」：朴素，灰白金属 / 皮革 / 木质，**无光效**；
- 接着 3 把「特别」：做工精良，一点点**绿色**点缀（边饰或宝石），无光晕；
- 接着 3 把「稀有」：精致，一点点**紫色**点缀和很淡的紫色微光；
- 最后 1 把（`w10`）是**传说**：华丽，**金色光晕和能量粒子**，与已交付的传说武器同一档次。

提示词模板：
```text
2D Chinese wuxia anime game weapon icon (1:1), isolated on pure solid white #FFFFFF background, single item only, centered with generous empty margin, tilted 45 degrees, NO hand, NO character, NO frame, NO plate, NO text, NO watermark. Crisp hand-painted RPG icon style, bold simple silhouette readable at 48px, same series as the existing legendary weapon icons. Color theme: [职业配色]. Quality tier: [品级描述]. The weapon: [名称] — [画面提示].
```
''')
for sc in ('fist', 'sword', 'blade', 'spear'):
    L.append(f"\n### {SN[sc]}　配色：{COL[sc]}　→ 交付 `gear_weapons_{sc}_256.zip`\n")
    L.append("| 文件名 | 名称 | 品级 | 画面提示 |\n|---|---|---|---|")
    for i, it in enumerate(W[sc][:10]):
        f = it['icon'].split('/')[1]
        t = TIER(i)
        L.append(f"| `{sc}_{f}.png` | {it['name']} | {t[0]}：{t[1]} | {CUE.get(it['name'], '')} |")
L.append('''
## 三、B 批：九式 9 张（九变剑的九个式；`assets/icons/shi/`）
**剑客的招牌系统**，每个式是一种「变」。风格：**冰蓝 / 银白**的发光图标，每个都是「一柄剑 + 该变的效果」，彼此要能一眼区分，与已交付的天赋图标同一系列。

提示词模板：
```text
2D Chinese wuxia anime game skill-variant icon (1:1), isolated on pure solid white #FFFFFF background, single subject centered with generous empty margin, NO frame, NO plate, NO text, NO watermark. Crisp hand-painted glowing RPG icon style, ice-blue and silver sword energy, bold silhouette readable at 48px. The icon abstractly depicts "[名称]": [画面提示].
```

| 文件名 | 名称 | 画面提示 |
|---|---|---|''')
for fid, nm, cue in SHI:
    L.append(f"| `{fid}.png` | {nm} | {cue} |")
L.append('''
## 四、C 批：轻功 7 张（`assets/icons/qinggong/`）
轻功图标显示在选轻功和局内技能栏里。风格：**轻灵的青绿 / 淡蓝光影**，以「速度、残影、轻盈」为主，**隐藏绝学要更华丽**（游龙戏凤要有传说感）。

提示词模板：
```text
2D Chinese wuxia anime game movement-skill icon (1:1), isolated on pure solid white #FFFFFF background, single subject centered with generous empty margin, NO frame, NO plate, NO text, NO watermark. Crisp hand-painted glowing RPG icon style, light airy cyan-teal and pale-blue motion energy, bold silhouette readable at 48px. The icon abstractly depicts "[名称]": [画面提示].
```

| 文件名 | 名称 | 画面提示 |
|---|---|---|''')
for fid, nm, cue in QG:
    L.append(f"| `{fid}.png` | {nm} | {cue} |")
L.append('''
## 五、接入（我这边的工作）
- 武器：`<职业>_wN.png` → `assets/icons/<职业>_weapons/wN.png`（直接覆盖旧图，文件名与装备数据里的图标字段一一对应，**不要改名**）。
- 九式 / 轻功：同名覆盖 `assets/icons/shi/`、`assets/icons/qinggong/`。
- 我统一缩放到 128×128，并把白底去掉。

## 六、建议顺序
先发每个职业各 1 张样图（普通 / 特别 / 稀有 / 传说各挑一档）确认「品级拉开差距」的效果，再批量画。
''')
(ROOT / 'docs/redraw/redraw_22_icons_p1.md').write_text("\n".join(L), encoding='utf-8')
print(len("\n".join(L)))
