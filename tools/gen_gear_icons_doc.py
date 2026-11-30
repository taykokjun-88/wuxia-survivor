#!/usr/bin/env python3
"""生成 docs/gear_icons_art_prompts.md（给 Gemini 的装备图标生图计划书）。改装备数据后重新运行。"""
import json, pathlib
ROOT = pathlib.Path(__file__).resolve().parent.parent
d = json.load(open(ROOT / 'data/game_data.json', encoding='utf-8'))
g = d['gear']; U = g['uniques']; W = g['slots'][0]['items_by_school']
SC = ['fist', 'sword', 'blade', 'spear']
SN = {'fist': '武者（拳套、指虎、护腕）', 'sword': '剑客（剑）', 'blade': '刀客（刀）', 'spear': '杨家将（枪、棍、杖）'}
SHORT = {'fist': '武者', 'sword': '剑客', 'blade': '刀客', 'spear': '杨家将'}
COL = {'fist': '金色 / 青绿，拳掌劲气', 'sword': '冰蓝 / 银白，剑气风雪', 'blade': '橙红 / 暗铁，刀魂血焰', 'spear': '银白 / 赤缨红，枪影棍势'}
STYLE = {  # 同一件装备，四个职业各自的风格（B 批每件都要画 4 版）
    'fist': '武者版：内家拳师的利落短打风格——布料、皮革、绑带为主，青绿色与金色点缀，贴身、轻便、不带金属甲片',
    'sword': '剑客版：白衣剑客的飘逸风格——素白、冰蓝、云纹、流苏、丝绸质感，轻盈修长，银色细节',
    'blade': '刀客版：刀客的粗犷风格——深色皮革与黑铁、铆钉、兽皮、红橙色布条与火纹，厚重、有磨损感',
    'spear': '杨家将版：沙场将门的铠甲风格——银白甲片、红缨、赤色披挂、金属包边，端正有军威',
}
VIS = {
 'fist_1': '赤红金色的重型拳套，掌背嵌一轮炽烈的红日纹，拳面迸出日冕般的火光',
 'fist_3': '厚重的岩石质感护手甲，裂纹中透出金色光，像能一拳崩山',
 'fist_4': '轻盈的银白指虎，缠绕流云与新月纹，带淡淡月光拖尾',
 'fist_5': '一串金色大念珠缠在拳套上，珠子发出金钟罩般的圆形光晕',
 'sword_1': '一柄通体雪白的长剑，剑身一道白色虹光贯穿，像白虹贯日',
 'sword_2': '冰蓝色的细长剑，剑身凝着寒潭般的蓝色水雾与冰晶，剑尖映出月影',
 'sword_4': '青碧色的剑，剑身周围飘散点点萤火般的绿蓝色光点',
 'sword_5': '漆黑的窄剑半隐在黑色剑鞘里，只露一线寒光，周身有淡淡残影',
 'blade_2': '暗红色的弯刀，刀刃像饱饮鲜血般泛着血红光泽，刀背有裂风纹',
 'blade_3': '刀身燃着赤红火焰的重刀，刀刃像烧红的铁，火线蜿蜒而上',
 'blade_4': '镶嵌碎星般银点的厚背断刀，刀身像夜空中的流星裂开',
 'blade_5': '幽蓝黑色的鬼头刀，刀身缠绕淡蓝色魂火与低语的幽灵面孔',
 'spear_2': '带鲜红长缨的银枪，枪缨像一团守护的火，枪头一圈金色魂纹',
 'spear_3': '沉重的金色镇岳棍，棍身浮雕山岳云纹，棍头像一座小山',
 'spear_4': '纤长青蓝色的长枪，枪身缠绕云气，枪尖拖出云带',
 'spear_5': '黑金色的玄武纹战杖，杖头是龟蛇缠绕的玄武形，沉稳厚重',
}
HINT = {
 '粗麻劲装': '粗麻布缝成的朴素短打劲装', '青云长衫': '青色云纹长衫', '玄铁软甲': '深灰色玄铁薄片拼成的软甲', '流水道袍': '淡蓝水波纹道袍', '金丝软甲': '金线织成的软甲',
 '白羽锦袍': '白色羽毛纹锦袍', '藤甲': '藤条编织的棕色护甲', '鱼鳞甲': '青灰色鱼鳞片叠成的铠甲', '银丝蝉衣': '银白薄如蝉翼的轻衣', '荆棘刺甲': '布满尖刺的暗绿色皮甲',
 '束脚布裤': '束脚的朴素布裤', '踏风下裳': '轻盈的浅色下裳，带风纹', '乌金护腿': '乌金色金属护腿甲', '云纹战裙': '带云纹的战裙', '麻布短裤': '粗麻短裤',
 '虎纹裤': '黄黑虎纹裤', '青竹护膝裤': '带青竹护膝的裤', '铁骨裤': '带铁片加固的厚裤', '流云袴': '飘逸的流云纹宽袴', '无影下裳': '深色近乎隐形的轻薄下裳',
 '草编短靴': '稻草编织的短靴', '追风快靴': '轻便带风纹的快靴', '踏雪云履': '白色云纹的雪地靴', '行云战靴': '带云纹的皮制战靴', '布底快鞋': '素色布底快鞋',
 '铁头靴': '靴头包铁的重靴', '飞燕靴': '带燕尾纹的轻靴', '凌波靴': '蓝色水波纹的靴', '登云履': '带祥云的高底履', '疾风履': '青绿带疾风纹的轻履',
 '平安玉佩': '绿色平安扣玉佩', '养气香囊': '绣花香囊，淡紫色', '龙骨扳指': '龙骨质地的白色扳指', '天机锦囊': '金色锦囊，带八卦纹', '青铜护符': '青铜护身符',
 '玉蝉': '翠绿的玉雕蝉', '铜钱串': '一串铜钱', '菩提子': '一串深色菩提珠', '响尾铜铃': '金色小铜铃', '九转玉珏': '九转纹的青白玉珏',
}
L = []
L.append("""# 《群侠千招》装备图标生图计划书（给 Gemini）：传说武器 + 防具饰品（分职业风格）

> **使用方式**：把提示词发给 Gemini 网页版，按「文件名」保存，上传到 Google Drive 文件夹 **`wuxia-survivor-gear-icons`** 的对应子文件夹。上传后告诉我，我来抠白底、缩放、接入装备界面。
> 要点：**同一件装备，四个职业各有自己风格的一版图标**——武者穿的「青云长衫」和剑客、刀客、杨家将穿的看起来不一样。装备数值仍然共用，只是图标按职业换风格。
> 本批共 **176 张**：
> - **A 批 传说武器 16 张**（每职业 4 张；每个职业共 5 种传说武器，第 5 种沿用现有 `w10` 图标）；
> - **B 批 防具饰品 160 张**（上衣 / 下半身 / 鞋子 / 配饰各 10 件 × 4 个职业风格）。

## 一、统一规格
- **方形 1:1，1024×1024**，主体居中，**四周留至少 12% 空白**（游戏里会套品级边框并缩到约 64px）。
- **背景：纯白 `#FFFFFF`**（我自动抠透明）；**只画物品本体**，不要边框、底板、文字、数字、水印、手和人物。
- 缩到 64px 仍能一眼认出：**主体大、轮廓清晰、颜色鲜明**，不要太多小碎细节。
- 画风：二次元精致 RO 风格的发光物品图标，和游戏里已有的武器图标（`assets/icons/*_weapons/`）同一系列。
- 俯视 / 3/4 斜放的单件物品；武器斜 45° 摆放（从左下指向右上）更好看。

## 二、A 批：传说武器（16 张，上传到 `A_传说武器/`）
传说武器要有「传说感」：**除了物品本体，要有金色或对应属性色的光晕 / 粒子 / 能量**，比 B 批普通装备华丽得多。每把武器的**独门词条**决定它的画面特征。

提示词模板：
```text
2D Chinese wuxia anime game LEGENDARY weapon icon (1:1), isolated on pure solid white #FFFFFF background, single item only, centered with generous empty margin, tilted 45 degrees, NO hand, NO character, NO frame, NO text, NO watermark. Crisp hand-painted glowing RPG icon style, bold simple silhouette readable at 64px, golden legendary aura and energy particles. Color theme: [职业配色]. The weapon: [名称] — [画面提示].
```
""")
for sc in SC:
    L.append(f"\n### {SN[sc]}　配色：{COL[sc]}\n")
    L.append("| 文件名 | 名称 | 独门词条（决定画面特征） | 画面提示 |\n|---|---|---|---|")
    for n, it in enumerate(W[sc][10:14]):
        u = it['unique']
        L.append(f"| `{sc}_w{11+n}.png` | {it['name']} | **{U[u]['name']}**：{U[u]['text']} | {VIS[u]} |")
    it9 = W[sc][9]
    L.append(f"\n> 第 5 种传说武器 **{it9['name']}**（独门词条「{U[it9['unique']]['name']}」）沿用现有图标 `{it9['icon']}`，不用画（觉得旧图不够「传说」，验收时告诉我再补）。")
L.append("""
## 三、B 批：防具与饰品（160 张，上传到 `B_防具饰品/<职业>/`）
普通装备，**不要传说光晕**，只要干净、有辨识度。要求：
1. **同一部位的 10 件必须彼此一眼能区分**（颜色、款式、材质各不相同）；
2. **同一件装备的 4 个职业版本，要看得出是「同一件的不同风格」**（名字、主色调保持一致，款式和材质按职业调整）；
3. 同一职业的 40 件（4 个部位）整体风格统一。

四个职业的风格要求：
""")
for sc in SC:
    L.append(f"- **{STYLE[sc]}**　→ 子文件夹 `B_防具饰品/{SHORT[sc]}/`，文件名前缀 `{sc}_`")
L.append("""
提示词模板（每件装备 × 4 个职业各发一次）：
```text
2D Chinese wuxia anime game equipment icon (1:1), isolated on pure solid white #FFFFFF background, single item only, centered with generous empty margin, NO hand, NO character, NO frame, NO text, NO watermark. Crisp hand-painted RPG icon style, bold simple silhouette readable at 64px, soft clean lighting. The item: [名称]（[部位]）— [通用画面提示]. Style for this class: [职业风格].
```
""")
for s in g['slots'][1:]:
    L.append(f"\n### {s['name']}（10 件 × 4 职业 = 40 张）\n\n文件名格式：`<职业前缀>_{s['id']}_<序号>.png`，例如 `fist_{s['id']}_1.png`、`sword_{s['id']}_1.png`、`blade_{s['id']}_1.png`、`spear_{s['id']}_1.png`。\n")
    L.append("| 序号 | 名称 | 基础属性（仅供参考） | 通用画面提示（四个职业共用，再叠加各自风格） |\n|---|---|---|---|")
    for n, it in enumerate(s['items']):
        base = '、'.join(it['base'].keys())
        L.append(f"| {n+1} | {it['name']} | {base} | {HINT.get(it['name'], '')} |")
L.append("""
## 四、交付规格（请 Gemini 出完图后按这个压缩）
- 每张 PNG **缩放到 256×256**（LANCZOS，保持 RGBA / 保留白底即可，不要改文件名）。游戏里装备格子最大才 74 像素，256 足够清晰，文件小（一张几十 KB）。
- **打成 zip 交付**：A 批 1 个 zip（`gear_A_legendary_256.zip`）；B 批每个职业 1 个 zip（`gear_B_fist_256.zip`、`gear_B_sword_256.zip`、`gear_B_blade_256.zip`、`gear_B_spear_256.zip`）。zip 里直接放 PNG，文件名保持上面表里的名字。
- 压缩用的话（可直接发给 Gemini）：「请用 Python + Pillow 把我交付的全部装备图标每张缩放到 256×256（LANCZOS，保持 RGBA，不要改文件名），再按 A 批 / B 批的四个职业分别打成 zip。」

## 五、接入方式（我这边的工作）
- A 批放 `assets/icons/<职业>_weapons/w11~w14.png`；B 批放 `assets/icons/gear_items/<职业>_<部位>_<序号>.png`。
- 游戏里**取图优先用本职业的版本，没有就回退到旧图标**，所以可以分批上线，不用等全部画完。
- 我统一缩放到 64×64，品级边框和光晕在游戏里叠加。

## 六、建议顺序（176 张很多，建议分批）
1. 先发 **A 批每个职业各 1 张样图（共 4 张）** + **B 批「上衣第 1 件」的 4 个职业版（4 张）** 确认风格；
2. A 批 16 张验收；
3. B 批先做每个部位的前 3 件（3×4×4 = 48 张），玩家最常见的是低品级装备；再补其余。
""")
(ROOT / 'docs/gear_icons_art_prompts.md').write_text("\n".join(L), encoding='utf-8')
print("ok", len("\n".join(L)))
