# 《群侠千招》天赋界面「职业皮肤」生图计划书（给 Gemini）

> **目标**：把天赋树界面从「程序画的平面方块」升级成和局内 HUD 框同一风格的精致界面。**每个职业一套皮肤**（和 HUD 框一一对应）：
> 武者 = 青玉与古铜金；剑客 = 冰银与流苏；刀客 = 熔岩黑铁；杨家将 = 金银铠甲与红缨。
> 参考：`assets/ui/hud/hud_compact_<职业>.png` 和 `hud_expanded_<职业>.png`（局内 HUD 框，已有的好看的那批）——**画风、材质、用色请严格和它们保持一致**。
> 共 **44 张**：每职业 8 张（整屏边框 1 + 卡片框 1 + 节点牌匾 6 种状态）= 32 张，加每个职业的三个系背景 12 张。

## 一、统一规格
- **背景一律是纯洋红 `#FF00FF`**（我按颜色自动抠透明）：①画面外的空白；②**边框内部「要透出界面内容」的空洞**，都必须是**纯洋红实色、无渐变、无阴影、无杂点**。物体本身**不要用洋红或接近洋红的颜色**。
- 只画物体本身，**不要文字、不要数字、不要水印、不要人物**。
- 二次元精致 RO 风格，高细节，金属 / 玉石 / 皮革质感清晰，和 HUD 框同一系列。
- 交付：每张 PNG 按下面「交付尺寸」缩放，**按职业各打成一个 zip**（`talent_skin_fist.zip` 等），文件名保持下表名字；背景图单独一个 zip（`talent_skin_bg.zip`）。

| 类型 | 画幅 | 交付尺寸（缩放到） |
|---|---|---|
| 整屏边框 `screen_frame` | 16:9 | 1280×720 |
| 卡片框 `card_frame` | 3:4 竖幅 | 384×512 |
| 节点牌匾 `plaque_*` | 16:9 画布，牌匾居中占约 85% 宽 | 保持 1024 宽，我自己裁切 |
| 系背景 `bg_*` | 16:9 | 1280×720 |

## 二、各资产说明
- **整屏边框 `<职业>_screen_frame.png`**：整个天赋界面的外框。四边是窄边带（约占画面 6%），四角有华丽的角饰，中间大面积洋红。上下边可以更宽一点（上边中间可有一个小小的徽记位）。**边框要能整体铺满屏幕、不能有不对称的歪斜**。
- **卡片框 `<职业>_card_frame.png`**：套在每条招式链卡片外面的框，会用「九宫格」拉伸，所以：**四边是同一种可重复的纹样（上下、左右各自均匀）**，四个角是独立的角饰，边带厚度均匀（约 10% 画面），**中间大面积洋红**。
- **节点牌匾 `<职业>_plaque_<状态>.png`**：每个天赋节点的底牌——一块**横向长条牌匾（约 6:1）**，**左端有一个圆形的凹槽（凹槽内部是洋红，用来放图标）**，右侧是一块稍深的长方形区域（用来放文字，**区域内部是平整的深色，不要花纹**）。6 种状态要「一眼看出是同一块牌匾的不同状态」，**形状、尺寸、位置完全一致**，只有材质、光效、颜色不同。
- **系背景 `bg_<职业>_<系>.jpg`**：每个系页面的底图（16:9，**暗调、低对比**，细节集中在边缘，中间留给节点），不要人物，不要文字。刚 / 柔 / 灵 的氛围见下表。

## 三、提示词模板
**整屏边框**
```text
2D Chinese wuxia anime game UI, a full-screen ornamental border frame (16:9). [职业风格描述]. The center is a large area filled with PERFECTLY FLAT solid magenta #FF00FF (no gradient, no shadow) where the interface will show through; the outside of the frame is also flat solid magenta. Narrow side bands, ornate corner pieces, symmetrical, hand-painted high-detail RPG UI style matching the class HUD frames. NO text, NO characters, NO watermark, do not use magenta in the artwork itself.
```
**卡片框**
```text
2D Chinese wuxia anime game UI, a rectangular panel frame (3:4 portrait) designed for 9-slice stretching. [职业风格描述]. Uniform border band with repeatable edge ornament pattern, four distinct corner ornaments, large center AND outside filled with PERFECTLY FLAT solid magenta #FF00FF. Hand-painted high-detail RPG UI style. NO text, NO characters, NO watermark, do not use magenta in the artwork.
```
**节点牌匾**
```text
2D Chinese wuxia anime game UI, a horizontal skill-node plaque (about 6:1 aspect) centered on a 16:9 canvas filling about 85% of the width. [职业风格描述]. At the LEFT end a circular socket whose inside is flat solid magenta #FF00FF (for an icon); the RIGHT part is a plain darker rectangular label area with a smooth flat dark fill (no pattern). State: [状态描述]. The whole canvas outside the plaque is flat solid magenta #FF00FF. Hand-painted high-detail RPG UI style. NO text, NO watermark, do not use magenta in the artwork.
```
**系背景**
```text
Dark atmospheric 16:9 fantasy wuxia background, low contrast, detail concentrated at the edges with a calm empty center. [系氛围]. Painterly Chinese ink-and-color style, NO characters, NO text, NO watermark.
```


## 四、清单


### 武者（青玉与古铜金）　`fist_*`

职业风格描述（填进模板的 [职业风格描述]）：`Ornate jade-green enamel and antique bronze-gold frame with swirling scroll ornaments and a small yin-yang crest, dark smoky glass interior, emerald glow along the edges`

| 文件名 | 说明 |
|---|---|
| `fist_screen_frame.png` | 整屏边框 |
| `fist_card_frame.png` | 卡片框（九宫格） |
| `fist_plaque_locked.png` | 节点牌匾 · 锁定（还不能点）：dull, cold and dim: tarnished grey metal, no glow, no color, looks sealed/inactive |
| `fist_plaque_open.png` | 节点牌匾 · 可点（条件已满足）：clean polished metal in the school color, a soft inviting inner glow, looks ready and active |
| `fist_plaque_ranked.png` | 节点牌匾 · 已加点（已有点数）：richer color and a stronger glow, energy swirling in the frame, looks powered-up |
| `fist_plaque_maxed.png` | 节点牌匾 · 点满：brilliant gold edges, radiant light bloom, tiny sparkles, looks complete and glorious |
| `fist_plaque_cap.png` | 节点牌匾 · 终极节点：larger ornate plaque with a golden crown/crest on top and wing-like ornaments, premium and dramatic |
| `fist_plaque_peak.png` | 节点牌匾 · 巅峰节点：the most magnificent plaque: radiant halo rays, gold and gemstone details, aura of power |

### 剑客（冰银与流苏）　`sword_*`

职业风格描述（填进模板的 [职业风格描述]）：`Elegant silvery-white filigree frame with frosty pale-blue edge glow, slender sword motifs and a hanging jade-blue tassel knot at one corner, deep navy-ink interior`

| 文件名 | 说明 |
|---|---|
| `sword_screen_frame.png` | 整屏边框 |
| `sword_card_frame.png` | 卡片框（九宫格） |
| `sword_plaque_locked.png` | 节点牌匾 · 锁定（还不能点）：dull, cold and dim: tarnished grey metal, no glow, no color, looks sealed/inactive |
| `sword_plaque_open.png` | 节点牌匾 · 可点（条件已满足）：clean polished metal in the school color, a soft inviting inner glow, looks ready and active |
| `sword_plaque_ranked.png` | 节点牌匾 · 已加点（已有点数）：richer color and a stronger glow, energy swirling in the frame, looks powered-up |
| `sword_plaque_maxed.png` | 节点牌匾 · 点满：brilliant gold edges, radiant light bloom, tiny sparkles, looks complete and glorious |
| `sword_plaque_cap.png` | 节点牌匾 · 终极节点：larger ornate plaque with a golden crown/crest on top and wing-like ornaments, premium and dramatic |
| `sword_plaque_peak.png` | 节点牌匾 · 巅峰节点：the most magnificent plaque: radiant halo rays, gold and gemstone details, aura of power |

### 刀客（熔岩黑铁）　`blade_*`

职业风格描述（填进模板的 [职业风格描述]）：`Rugged blackened-iron frame with heavy rivets, jagged blade-spike ornaments and glowing molten-orange lava cracks along the edges, charred dark interior`

| 文件名 | 说明 |
|---|---|
| `blade_screen_frame.png` | 整屏边框 |
| `blade_card_frame.png` | 卡片框（九宫格） |
| `blade_plaque_locked.png` | 节点牌匾 · 锁定（还不能点）：dull, cold and dim: tarnished grey metal, no glow, no color, looks sealed/inactive |
| `blade_plaque_open.png` | 节点牌匾 · 可点（条件已满足）：clean polished metal in the school color, a soft inviting inner glow, looks ready and active |
| `blade_plaque_ranked.png` | 节点牌匾 · 已加点（已有点数）：richer color and a stronger glow, energy swirling in the frame, looks powered-up |
| `blade_plaque_maxed.png` | 节点牌匾 · 点满：brilliant gold edges, radiant light bloom, tiny sparkles, looks complete and glorious |
| `blade_plaque_cap.png` | 节点牌匾 · 终极节点：larger ornate plaque with a golden crown/crest on top and wing-like ornaments, premium and dramatic |
| `blade_plaque_peak.png` | 节点牌匾 · 巅峰节点：the most magnificent plaque: radiant halo rays, gold and gemstone details, aura of power |

### 杨家将（金银铠甲与红缨）　`spear_*`

职业风格描述（填进模板的 [职业风格描述]）：`Imperial gold-and-silver armor-plate frame with studded rivets, crossed spear tips at the corners and a red silk tassel, dark steel-blue interior`

| 文件名 | 说明 |
|---|---|
| `spear_screen_frame.png` | 整屏边框 |
| `spear_card_frame.png` | 卡片框（九宫格） |
| `spear_plaque_locked.png` | 节点牌匾 · 锁定（还不能点）：dull, cold and dim: tarnished grey metal, no glow, no color, looks sealed/inactive |
| `spear_plaque_open.png` | 节点牌匾 · 可点（条件已满足）：clean polished metal in the school color, a soft inviting inner glow, looks ready and active |
| `spear_plaque_ranked.png` | 节点牌匾 · 已加点（已有点数）：richer color and a stronger glow, energy swirling in the frame, looks powered-up |
| `spear_plaque_maxed.png` | 节点牌匾 · 点满：brilliant gold edges, radiant light bloom, tiny sparkles, looks complete and glorious |
| `spear_plaque_cap.png` | 节点牌匾 · 终极节点：larger ornate plaque with a golden crown/crest on top and wing-like ornaments, premium and dramatic |
| `spear_plaque_peak.png` | 节点牌匾 · 巅峰节点：the most magnificent plaque: radiant halo rays, gold and gemstone details, aura of power |

### 系背景（12 张，放进 `talent_skin_bg.zip`）

| 文件名 | 说明 |
|---|---|
| `bg_fist_gang.jpg` | 武者 · 刚系：warm crimson and ember orange: sheer cliffs, rock, forge-fire sparks, strength；融入「青玉与古铜金」的色调 |
| `bg_fist_rou.jpg` | 武者 · 柔系：cool teal and jade: flowing water, mist, bamboo silhouettes, softness；融入「青玉与古铜金」的色调 |
| `bg_fist_ling.jpg` | 武者 · 灵系：violet and starlight: drifting clouds, faint constellations, spirit lights, agility；融入「青玉与古铜金」的色调 |
| `bg_sword_gang.jpg` | 剑客 · 刚系：warm crimson and ember orange: sheer cliffs, rock, forge-fire sparks, strength；融入「冰银与流苏」的色调 |
| `bg_sword_rou.jpg` | 剑客 · 柔系：cool teal and jade: flowing water, mist, bamboo silhouettes, softness；融入「冰银与流苏」的色调 |
| `bg_sword_ling.jpg` | 剑客 · 灵系：violet and starlight: drifting clouds, faint constellations, spirit lights, agility；融入「冰银与流苏」的色调 |
| `bg_blade_gang.jpg` | 刀客 · 刚系：warm crimson and ember orange: sheer cliffs, rock, forge-fire sparks, strength；融入「熔岩黑铁」的色调 |
| `bg_blade_rou.jpg` | 刀客 · 柔系：cool teal and jade: flowing water, mist, bamboo silhouettes, softness；融入「熔岩黑铁」的色调 |
| `bg_blade_ling.jpg` | 刀客 · 灵系：violet and starlight: drifting clouds, faint constellations, spirit lights, agility；融入「熔岩黑铁」的色调 |
| `bg_spear_gang.jpg` | 杨家将 · 刚系：warm crimson and ember orange: sheer cliffs, rock, forge-fire sparks, strength；融入「金银铠甲与红缨」的色调 |
| `bg_spear_rou.jpg` | 杨家将 · 柔系：cool teal and jade: flowing water, mist, bamboo silhouettes, softness；融入「金银铠甲与红缨」的色调 |
| `bg_spear_ling.jpg` | 杨家将 · 灵系：violet and starlight: drifting clouds, faint constellations, spirit lights, agility；融入「金银铠甲与红缨」的色调 |

## 五、我这边的接入（供你参考）
- 文件放 `assets/ui/skin/<职业>/`：整屏边框、卡片框做成九宫格贴图；节点牌匾替换现在的矩形，图标放进左边圆槽，名字和点数格画在右边区域；状态切换时牌匾换图并带发光和涟漪；系背景替换现在压暗的立绘。
- **没有交图的职业仍用现在的程序画法**，所以可以一个职业一个职业地换。

## 六、建议顺序（44 张，建议先做一个职业当样板）
1. **先做「武者」一套 8 张 + 武者三个系背景 3 张 = 11 张**，我接进去看效果；风格对了再做另外三个职业；
2. 武者样板里，先发 `plaque_locked` 和 `plaque_open` 两张确认「牌匾形状和圆槽」，确认后再出其余四种状态（保证 6 张形状一致）。
