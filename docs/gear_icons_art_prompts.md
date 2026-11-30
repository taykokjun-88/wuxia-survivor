# 《群侠千招》装备图标生图计划书（给 Gemini）：传说武器 + 防具饰品

> **使用方式**：把提示词发给 Gemini 网页版，按「文件名」保存，上传到 Google Drive 文件夹 **`wuxia-survivor-gear-icons`** 的子文件夹 `A_传说武器` / `B_防具饰品`。上传后告诉我，我来抠白底、缩放、接入游戏装备界面。
> 背景：装备界面改成了图标网格。目前**传说武器每个职业只有 1 种、而且没有专属词条**；**上衣 / 下半身 / 鞋子 / 饰品 40 件装备共用每个职业各 1 张图标**，看起来全是一样的。这一批解决这两件事：
> - **A 批：16 张新的传说武器图标**（每职业 4 张；每个职业的传说武器现在共 5 种，第 5 种用现有的 `w10` 图标，不用画）。
> - **B 批：40 张防具 / 饰品图标**（上衣 / 下半身 / 鞋子 / 配饰各 10 件，**每件一张**，所有职业通用）。

## 一、统一规格
- **方形 1:1，1024×1024**，主体居中，**四周留至少 12% 空白**（游戏里会套品级边框并缩到约 64px）。
- **背景：纯白 `#FFFFFF`**（我自动抠透明）；**只画物品本体**，不要边框、底板、文字、数字、水印、手和人物。
- 缩到 64px 仍能一眼认出：**主体大、轮廓清晰、颜色鲜明**，不要太多小碎细节。
- 画风：二次元精致 RO 风格的发光物品图标，和游戏里已有的武器图标（`assets/icons/*_weapons/`）同一系列。
- 俯视 / 3/4 斜放的单件物品，**斜 45° 摆放**（武器从左下指向右上）更好看。

## 二、A 批：传说武器（16 张，上传到 `A_传说武器/`）
传说武器要有「传说感」：**除了物品本体，要有金色或对应属性色的光晕 / 粒子 / 能量**，比 B 批普通装备华丽得多。每把武器的**独门词条**决定它的画面特征，见下表。

提示词模板：
```text
2D Chinese wuxia anime game LEGENDARY weapon icon (1:1), isolated on pure solid white #FFFFFF background, single item only, centered with generous empty margin, tilted 45 degrees, NO hand, NO character, NO frame, NO text, NO watermark. Crisp hand-painted glowing RPG icon style, bold simple silhouette readable at 64px, golden legendary aura and energy particles. Color theme: [职业配色]. The weapon: [名称] — [画面提示].
```


### 武者（拳套、指虎、护腕）　配色：金色 / 青绿，拳掌劲气

| 文件名 | 名称 | 独门词条（决定画面特征） | 画面提示 |
|---|---|---|---|
| `fist_w11.png` | 赤阳金刚套 | **金刚震脉**：暴击时 20% 几率追加一道拳风，对目标周围造成 70% 伤害 | 赤红金色的重型拳套，掌背嵌一轮炽烈的红日纹，拳面迸出日冕般的火光 |
| `fist_w12.png` | 裂地崩山手甲 | **崩山震脉**：每第 6 次命中同一敌人，使其眩晕 1 秒（对 Boss 效果大减） | 厚重的岩石质感护手甲，裂纹中透出金色光，像能一拳崩山 |
| `fist_w13.png` | 流云逐月指虎 | **追月步**：击杀敌人后 3 秒内，移动速度 +30% | 轻盈的银白指虎，缠绕流云与新月纹，带淡淡月光拖尾 |
| `fist_w14.png` | 无相金钟念珠 | **金钟自护**：受到伤害时，获得最大气血 15% 的护盾（冷却 10 秒） | 一串金色大念珠缠在拳套上，珠子发出金钟罩般的圆形光晕 |

> 第 5 种传说武器 **漩涡拳套**（独门词条「归元不灭」）沿用现有图标 `fist_weapons/w10`，**不用画**（如果你觉得旧图不够「传说」，可以在验收时告诉我，再补一张）。

### 剑客（剑）　配色：冰蓝 / 银白，剑气风雪

| 文件名 | 名称 | 独门词条（决定画面特征） | 画面提示 |
|---|---|---|---|
| `sword_w11.png` | 白虹贯日剑 | **白虹**：冲刺后 3 秒内，下一次攻击必定暴击 | 一柄通体雪白的长剑，剑身一道白色虹光贯穿，像白虹贯日 |
| `sword_w12.png` | 寒潭映月剑 | **寒潭**：对被减速或定身的敌人，伤害 +30% | 冰蓝色的细长剑，剑身凝着寒潭般的蓝色水雾与冰晶，剑尖映出月影 |
| `sword_w13.png` | 碧波流萤剑 | **流萤**：击杀敌人时 8% 几率回复 5% 气血和 12 点内力 | 青碧色的剑，剑身周围飘散点点萤火般的绿蓝色光点 |
| `sword_w14.png` | 藏锋无影剑 | **无影**：受到伤害后 1.5 秒内，闪避率 +40% | 漆黑的窄剑半隐在黑色剑鞘里，只露一线寒光，周身有淡淡残影 |

> 第 5 种传说武器 **断云剑**（独门词条「引雷」）沿用现有图标 `sword_weapons/w10`，**不用画**（如果你觉得旧图不够「传说」，可以在验收时告诉我，再补一张）。

### 刀客（刀）　配色：橙红 / 暗铁，刀魂血焰

| 文件名 | 名称 | 独门词条（决定画面特征） | 画面提示 |
|---|---|---|---|
| `blade_w11.png` | 裂风血饮刀 | **饮血**：气血低于 50% 时，造成伤害的 5% 转为气血 | 暗红色的弯刀，刀刃像饱饮鲜血般泛着血红光泽，刀背有裂风纹 |
| `blade_w12.png` | 焚岳赤焰刀 | **焚岳**：命中有 15% 几率点燃目标，3 秒内每秒受到约 40% 伤害 | 刀身燃着赤红火焰的重刀，刀刃像烧红的铁，火线蜿蜒而上 |
| `blade_w13.png` | 碎星断流刀 | **斩将**：对精英和 Boss 造成的伤害 +20% | 镶嵌碎星般银点的厚背断刀，刀身像夜空中的流星裂开 |
| `blade_w14.png` | 幽冥噬魂刀 | **噬魂**：刀魂满时，造成的伤害 +25% | 幽蓝黑色的鬼头刀，刀身缠绕淡蓝色魂火与低语的幽灵面孔 |

> 第 5 种传说武器 **斩蛟宝刀**（独门词条「沉海」）沿用现有图标 `blade_weapons/w10`，**不用画**（如果你觉得旧图不够「传说」，可以在验收时告诉我，再补一张）。

### 杨家将（枪、棍、杖）　配色：银白 / 赤缨红，枪影棍势

| 文件名 | 名称 | 独门词条（决定画面特征） | 画面提示 |
|---|---|---|---|
| `spear_w11.png` | 赤缨守魂枪 | **守魂**：格挡成功后 3 秒内，造成的伤害 +35% | 带鲜红长缨的银枪，枪缨像一团守护的火，枪头一圈金色魂纹 |
| `spear_w12.png` | 金阙镇岳棍 | **镇岳**：每 4 秒，震退并眩晕身边的敌人 0.6 秒 | 沉重的金色镇岳棍，棍身浮雕山岳云纹，棍头像一座小山 |
| `spear_w13.png` | 青锋追云枪 | **追云**：每击杀 15 个敌人，释放一道环形枪气（约 1.5 倍基础伤害） | 纤长青蓝色的长枪，枪身缠绕云气，枪尖拖出云带 |
| `spear_w14.png` | 玄武镇军杖 | **镇军**：受到的伤害 -10%；气血低于 30% 时额外 -20% | 黑金色的玄武纹战杖，杖头是龟蛇缠绕的玄武形，沉稳厚重 |

> 第 5 种传说武器 **龙胆亮银枪**（独门词条「龙胆」）沿用现有图标 `spear_weapons/w10`，**不用画**（如果你觉得旧图不够「传说」，可以在验收时告诉我，再补一张）。

## 三、B 批：防具与饰品（40 张，上传到 `B_防具饰品/`）
普通装备，**不要传说光晕**，只要干净、有辨识度。同一部位的 10 件**必须彼此一眼能区分**（颜色、款式、材质各不相同）。

提示词模板：
```text
2D Chinese wuxia anime game equipment icon (1:1), isolated on pure solid white #FFFFFF background, single item only, centered with generous empty margin, NO hand, NO character, NO frame, NO text, NO watermark. Crisp hand-painted RPG icon style, bold simple silhouette readable at 64px, soft clean lighting. The item: [名称]（[部位]）— [画面提示].
```


### 上衣（10 件）

| 文件名 | 名称 | 基础属性（仅供参考） | 画面提示 |
|---|---|---|---|
| `coat_1.png` | 粗麻劲装 | max_hp、armor | 粗麻布缝成的朴素短打劲装，米褐色 |
| `coat_2.png` | 青云长衫 | max_hp、speed_pct | 青色云纹长衫，飘逸 |
| `coat_3.png` | 玄铁软甲 | max_hp、armor | 深灰色玄铁薄片拼成的软甲 |
| `coat_4.png` | 流水道袍 | max_hp、neili_regen | 淡蓝水波纹道袍 |
| `coat_5.png` | 金丝软甲 | max_hp、block_chance | 金线织成的软甲，金色细纹 |
| `coat_6.png` | 白羽锦袍 | max_hp、dodge_chance | 白色羽毛纹锦袍，轻盈 |
| `coat_7.png` | 藤甲 | max_hp、armor | 藤条编织的棕色护甲 |
| `coat_8.png` | 鱼鳞甲 | max_hp、armor | 青灰色鱼鳞片叠成的铠甲 |
| `coat_9.png` | 银丝蝉衣 | max_hp、thorns | 银白薄如蝉翼的轻衣 |
| `coat_10.png` | 荆棘刺甲 | max_hp、thorns、armor | 布满尖刺的暗绿色皮甲 |

### 下半身（10 件）

| 文件名 | 名称 | 基础属性（仅供参考） | 画面提示 |
|---|---|---|---|
| `pants_1.png` | 束脚布裤 | max_hp、neili_regen | 束脚的朴素布裤 |
| `pants_2.png` | 踏风下裳 | speed_pct、max_hp | 轻盈的浅色下裳，带风纹 |
| `pants_3.png` | 乌金护腿 | armor、max_hp | 乌金色金属护腿甲 |
| `pants_4.png` | 云纹战裙 | max_hp、neili_regen、luck | 带云纹的战裙 |
| `pants_5.png` | 麻布短裤 | max_hp、hp_regen | 粗麻短裤 |
| `pants_6.png` | 虎纹裤 | max_hp、damage_pct | 黄黑虎纹裤 |
| `pants_7.png` | 青竹护膝裤 | max_hp、block_chance | 带青竹护膝的裤 |
| `pants_8.png` | 铁骨裤 | armor | 带铁片加固的厚裤 |
| `pants_9.png` | 流云袴 | speed_pct、dodge_chance | 飘逸的流云纹宽袴 |
| `pants_10.png` | 无影下裳 | dodge_chance、max_hp | 深色近乎隐形的轻薄下裳 |

### 鞋子（10 件）

| 文件名 | 名称 | 基础属性（仅供参考） | 画面提示 |
|---|---|---|---|
| `boots_1.png` | 草编短靴 | speed_pct、qg_cd_reduce | 稻草编织的短靴 |
| `boots_2.png` | 追风快靴 | speed_pct | 轻便带风纹的快靴 |
| `boots_3.png` | 踏雪云履 | qg_cd_reduce、speed_pct | 白色云纹的雪地靴 |
| `boots_4.png` | 行云战靴 | speed_pct、armor | 带云纹的皮制战靴 |
| `boots_5.png` | 布底快鞋 | speed_pct、cd_reduce | 素色布底快鞋 |
| `boots_6.png` | 铁头靴 | armor、speed_pct | 靴头包铁的重靴 |
| `boots_7.png` | 飞燕靴 | qg_cd_reduce | 带燕尾纹的轻靴 |
| `boots_8.png` | 凌波靴 | dodge_chance、speed_pct | 蓝色水波纹的靴 |
| `boots_9.png` | 登云履 | speed_pct、neili_regen | 带祥云的高底履 |
| `boots_10.png` | 疾风履 | speed_pct | 青绿带疾风纹的轻履 |

### 配饰（10 件）

| 文件名 | 名称 | 基础属性（仅供参考） | 画面提示 |
|---|---|---|---|
| `charm_1.png` | 平安玉佩 | crit_chance、max_neili | 绿色平安扣玉佩 |
| `charm_2.png` | 养气香囊 | max_neili、neili_regen | 绣花香囊，淡紫色 |
| `charm_3.png` | 龙骨扳指 | damage_pct、crit_mult | 龙骨质地的白色扳指 |
| `charm_4.png` | 天机锦囊 | luck、exp_pct | 金色锦囊，带八卦纹 |
| `charm_5.png` | 青铜护符 | armor、max_hp | 青铜护身符 |
| `charm_6.png` | 玉蝉 | pickup_heal、hp_regen | 翠绿的玉雕蝉 |
| `charm_7.png` | 铜钱串 | exp_pct、luck | 一串铜钱 |
| `charm_8.png` | 菩提子 | med_regen、max_neili | 一串深色菩提珠 |
| `charm_9.png` | 响尾铜铃 | cd_reduce、crit_chance | 金色小铜铃 |
| `charm_10.png` | 九转玉珏 | ying_dmg、max_neili | 九转纹的青白玉珏 |

## 四、接入方式（我这边的工作）
- A 批放 `assets/icons/<职业>_weapons/w11~w14.png`；B 批放 `assets/icons/gear_items/<部位>_<序号>.png`。游戏里**没有图的格子自动回退到旧图标**，所以可以分批上线。
- 我统一缩放到 64×64，品级边框和光晕在游戏里叠加。

## 五、建议顺序
1. 先发 A 批每个职业各 1 张样图（共 4 张）确认风格，再批量画；
2. A 批 16 张验收后，再做 B 批 40 张（可先只做每个部位前 3~5 件）。
