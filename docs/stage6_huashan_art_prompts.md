# 《群侠千招》第 6 关「华山之巅」宗师立绘与精灵美术提示词

> 对应任务：`T006` / `T023`｜撰写：策划「白书生」（`designer`）｜交接对象：美术「墨画师」（`artist`）  
> 设定依据：[`docs/stage6_huashan_masters.md`](stage6_huashan_masters.md)（老板 2026-11-30 已定稿招式名：**铁索裂沙刀**、**镇岳玄铁棍**）、[`docs/redraw/redraw_23_huashan.md`](redraw/redraw_23_huashan.md)  
> 风格基准：与第 4 关少林、第 5 关雁门（`assets/maps/yanmen/`）保持同一系列——**二次元精致复古日系水墨厚涂风**（提示词不含任何现成作品/IP 名）。

---

## 一、统一规范与配色锚点（开工前必看）

1. **预算提醒**：本清单共 **11 张**（关卡横幅 1 + 立绘 5 + 4 帧行走精灵表 5）。按公司规矩，生图超过 10 张需先报预算；建议按 `redraw_23_huashan.md` 第五节顺序，**先出 4 张宗师立绘（4 张）给老板确认风格与人设**，通过后再出其余立绘、横幅与精灵表（确保立绘与精灵为同一个人）。
2. **技术规格**：
   - **关卡横幅**：`16:9` → 交付 `1280×720` JPG，无文字、无水印、无 UI。
   - **Boss 立绘**：`1:1` 半身像 → 交付 `512×512` PNG，暗色云雾/契合气质背景，无文字、无水印。
   - **行走精灵表**：`16:9` 横向单排 **4 帧**行走循环 → 交付 `1280×720` JPG。角色**面向右侧**、脚底对齐同一水平基线、帧间距均匀、**纯白 `#FFFFFF` 背景**、无网格线、无文字、无地面阴影。
3. **版权与文字安全**：所有角色与招式均为 100% 原创；**画面中禁止出现任何汉字、招式名、门派匾额或水印**。
4. **同屏辨识配色锚点**（终局四位宗师同屏齐上，严禁撞色）：

| 文件前缀 | 角色 | 主色调 | 标志性视觉特征（立绘与精灵必须一致） |
|---|---|---|---|
| `hs_1` | 纪沧溟（东 · 剑） | **青碧 + 素白** | 青玉簪束发、袖口银线海浪暗纹、负青锋长剑 |
| `hs_2` | 厉寒沙（西 · 刀） | **沙褐 + 暗铁** | 左眼贯穿刀疤、风沙破边大氅、铁链缠绕厚背重刀 |
| `hs_3` | 段赤霄（南 · 拳） | **赤金 + 暗红** | 魁梧壮硕、赤色额带、无袖赤金劲装、赤铜指虎 + 炽热气浪 |
| `hs_4` | 赫连霜（北 · 枪） | **银白 + 冰蓝** | 银环高马尾、雪白银狐裘披肩、枪尖结霜寒铁长枪 |
| `mystic` | 神秘武者（结局） | **深暗 + 幽紫** | 宽大兜帽遮面、只露一线冷峻眼神与下颌、淡紫色气场 |

---

## 二、Batch 1：关卡横幅与 5 张人物立绘（`01_banner_and_portraits/`）

### 1. 关卡横幅 → `stage_banner.jpg`（`16:9` → `1280×720`）
```text
Cinematic 16:9 widescreen 2D Chinese wuxia ink-wash anime landscape banner. Mount Hua summit circular ancient bluestone dueling arena floating high above a vast sea of billowing white clouds at golden sunrise. Sunbeams piercing through drifting mist, gnarled cliffside pine trees, weathered sword-scarred stone steles and ancient stone lanterns framing the edge of the peak, distant jagged mountain peaks rising through the clouds. Epic serene and grand Chinese wuxia painterly game art style, same series as classic 2D ARPG banners, NO characters, NO text, NO watermark, NO UI.
```

### 2. 东 · 纪沧溟立绘 → `portrait_hs_1.png`（`1:1` → `512×512`）
```text
2D Chinese wuxia anime character bust portrait (1:1), dark misty blue-gray mountain-cloud background. "Ji Cangming", an elegant middle-aged East Sea sword hermit in his 40s with calm, composed expression, refined chiseled features, black hair half-tied with a pale jade hairpin and loose strands drifting in the wind. Wearing a flowing teal-blue scholar martial robe with white inner collar and delicate silver ocean-wave embroidery on the sleeves, an antique bronze-scabbarded longsword slung diagonally behind his back, faint cyan sword-aura wisps around his shoulder. Crisp painterly ink-and-color game portrait, same series as the other stage boss portraits, NO text, NO watermark.
```

### 3. 西 · 厉寒沙立绘 → `portrait_hs_2.png`（`1:1` → `512×512`）
```text
2D Chinese wuxia anime character bust portrait (1:1), dark swirling desert-dust and storm-cloud background. "Li Hansha", a stern weathered one-eyed western desert blade master in his 50s, bronze tanned skin, fierce sharp right eye, a deep vertical scar slashing across his closed left eye, short rugged stubble. Draped in a heavy tattered sand-brown desert cloak over dark iron chest armor, heavy black-iron chains wrapped across his shoulder and forearm, gripping the hilt of a massive notched heavy iron broadsword resting over his back. Crisp painterly ink-and-color game portrait, same series as the other stage boss portraits, NO text, NO watermark.
```

### 4. 南 · 段赤霄立绘 → `portrait_hs_3.png`（`1:1` → `512×512`）
```text
2D Chinese wuxia anime character bust portrait (1:1), dark ember-lit mountain-mist background with faint glowing sparks. "Duan Chixiao", a brawny heroic southern martial fist master in his 40s, broad muscular build, bold bushy eyebrows, confident fiery gaze, dark hair tied with a crimson forehead headband. Wearing sleeveless crimson-and-burnished-gold martial tunic showing muscular arms wrapped in dark red bracers, heavy red-bronze spiked knuckle gauntlets on his clenched fists, shimmering red-gold heat haze rising from his fists. Crisp painterly ink-and-color game portrait, same series as the other stage boss portraits, NO text, NO watermark.
```

### 5. 北 · 赫连霜立绘 → `portrait_hs_4.png`（`1:1` → `512×512`）
```text
2D Chinese wuxia anime character bust portrait (1:1), dark frosty indigo snow-mist background. "Helian Shuang", a cold sharp-eyed northern steppe spear master in his 30s, handsome austere expression, piercing icy gaze, black hair tied in a high ponytail with a silver ring. Wearing a sleek frost-white and ice-blue fitted martial robe draped with a thick snowy silver-fox fur shoulder mantle, holding a slender dark cold-iron spear diagonally with frost crystals gleaming on the spearhead and pale icy mist curling around him. Crisp painterly ink-and-color game portrait, same series as the other stage boss portraits, NO text, NO watermark.
```

### 6. 神秘武者立绘 → `portrait_mystic.png`（`1:1` → `512×512`）
```text
2D Chinese wuxia anime character bust portrait (1:1), deep dark void-mist background with subtle swirling pale-violet qi. A mysterious grandmaster shrouded in an oversized dark charcoal-indigo hooded cloak that conceals the face in deep shadow, revealing only a sharp serene glint of eyes beneath the hood rim and a calm resolute jawline, faint ethereal pale-purple (#c9a0ff) spiritual aura radiating softly from the silhouette, unfathomable transcendent presence. Crisp painterly ink-and-color game portrait, same series as the other stage boss portraits, NO text, NO watermark.
```

---

## 三、Batch 2：宗师 4 帧行走精灵表（`03_boss_sprites/`）

> **美术注意**：建议在 Batch 1 立绘获老板确认后，以对应立绘作为参考图（image-to-image / character reference）生成以下行走精灵表，确保服饰、配色与兵器完全一致。所有 Boss 体型略大于普通小怪，其中段赤霄（`hs_3`）体型最宽壮。

### 1. 纪沧溟行走精灵 → `hs_1_walk.jpg`（`16:9` → `1280×720`）
```text
2D Chinese wuxia ARPG game boss sprite sheet, single horizontal row of 4 composed walking animation frames facing right, evenly spaced, feet aligned on a straight horizontal baseline, isolated on pure solid white #FFFFFF background. "Ji Cangming", an elegant East Sea sword master in a flowing teal-blue scholar martial robe with silver ocean-wave hem embroidery and white inner collar, black hair tied with a pale jade hairpin, holding a slender glowing cyan-steel longsword calmly at his side with a bronze scabbard on his back, poised unhurried stride. Clean crisp hand-painted ink-outline game sprite, classic 2D stylized anime proportions (approx 1:4.3 head-to-body ratio), NO grid lines, NO text, NO shadow.
```

### 2. 厉寒沙行走精灵 → `hs_2_walk.jpg`（`16:9` → `1280×720`）
```text
2D Chinese wuxia ARPG game boss sprite sheet, single horizontal row of 4 heavy stalking walking animation frames facing right, evenly spaced, feet aligned on a straight horizontal baseline, isolated on pure solid white #FFFFFF background. "Li Hansha", a broad-shouldered one-eyed desert blade master wearing a tattered sand-brown wind cloak over dark iron armor, scar across left eye, dragging a massive notched black-iron heavy broadsword linked by thick iron chains wrapped around his waist and left arm, menacing powerful stride. Clean crisp hand-painted ink-outline game sprite, classic 2D stylized anime proportions (approx 1:4.3 head-to-body ratio), NO grid lines, NO text, NO shadow.
```

### 3. 段赤霄行走精灵 → `hs_3_walk.jpg`（`16:9` → `1280×720`）
```text
2D Chinese wuxia ARPG game boss sprite sheet, single horizontal row of 4 sturdy martial marching animation frames facing right, evenly spaced, feet aligned on a straight horizontal baseline, isolated on pure solid white #FFFFFF background. "Duan Chixiao", a large muscular southern fist master wearing a sleeveless crimson-and-gold martial tunic, crimson headband, gold-buckled belt, dark red wrist wraps, and heavy red-bronze knuckle gauntlets on raised clenched fists with faint golden-red heat glow, solid grounded heavy stance. Clean crisp hand-painted ink-outline game sprite, classic 2D stylized anime proportions (approx 1:4.3 head-to-body ratio), NO grid lines, NO text, NO shadow.
```

### 4. 赫连霜行走精灵 → `hs_4_walk.jpg`（`16:9` → `1280×720`）
```text
2D Chinese wuxia ARPG game boss sprite sheet, single horizontal row of 4 agile gliding walking animation frames facing right, evenly spaced, feet aligned on a straight horizontal baseline, isolated on pure solid white #FFFFFF background. "Helian Shuang", a slender agile northern spear master with a high silver-ring ponytail, wearing a frost-white and ice-blue fitted martial robe and a thick snowy silver-fox fur shoulder cloak, holding a long cold-iron spear diagonally with an ice-blue tassel and frosted gleaming spearhead, light swift stride. Clean crisp hand-painted ink-outline game sprite, classic 2D stylized anime proportions (approx 1:4.3 head-to-body ratio), NO grid lines, NO text, NO shadow.
```

### 5. 神秘武者行走精灵 → `mystic_walk.jpg`（`16:9` → `1280×720`，可选）
```text
2D Chinese wuxia ARPG game boss sprite sheet, single horizontal row of 4 slow floating-step walking animation frames facing right, evenly spaced, feet aligned on a straight horizontal baseline, isolated on pure solid white #FFFFFF background. A mysterious hooded wuxia grandmaster completely draped in a long flowing dark charcoal-indigo cloak with face hidden in deep hood shadow, hem billowing softly with faint translucent pale-violet aura wisps, unarmed, calm transcendent gait. Clean crisp hand-painted ink-outline game sprite, classic 2D stylized anime proportions (approx 1:4.3 head-to-body ratio), NO grid lines, NO text, NO shadow.
```

---

## 四、验收自检清单（交给美术交付前核对）

- [ ] 四位宗师立绘中，**青蓝 / 沙褐 / 赤金 / 银白** 四色区分明显，缩放到游戏小头像尺寸仍一眼可辨。
- [ ] 四张宗师行走精灵表均为**单排 4 帧、面向右侧、脚底对齐水平线、纯白 `#FFFFFF` 无阴影无网格线**。
- [ ] 立绘与对应行走精灵表的服饰特征一致（玉簪 + 海浪纹 / 独眼疤 + 链刀 / 额带 + 指虎 / 银狐裘 + 霜枪）。
- [ ] 全套图片无任何文字、水印、LOGO；交付后按公司规定在 `Jun-AI-Team/company/ai_content_register.md` 登记 AI 生成素材。
