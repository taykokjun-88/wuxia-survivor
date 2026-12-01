# 重置画面计划书 23（给 Gemini）：第 6 关「华山之巅」正式美术（草案，待你确认）

> **状态：草案。** 华山现在是借用占位（宗师用赤焰剑尊 / 铜臂罗汉 / 戒怒魔僧 / 铁浮屠统领的精灵，地面与物件借用雁门）。这份计划书把正式美术一次列全。**画之前请你确认两件事**：①四位宗师的外观设定（沿用 Gemini 之前给的原创设定，见下）；②场景氛围「云海论剑台」是否合意。
> 玩法回顾：**圆形论剑台（半径 560）、没有杂兵**；四位宗师依次登场（东纪沧溟 · 西厉寒沙 · 南段赤霄 · 北赫连霜），最后四人齐上；友军在台边观战；通关后神秘武者现身。台外是白茫茫的云海。
> 交付方式：**按下面的尺寸缩放后打成 zip 发给我**（和前几批一样），文件名保持下表名字。

## 一、统一规格
- 二次元精致复古日系水墨厚涂风格，与第 4 / 5 关美术同一系列（可参考 `assets/maps/yanmen/`）。
- 精灵 / 物件：**纯白 `#FFFFFF` 背景**（我自动抠透明），无文字、无水印、无网格线。
- 地面瓦片：**四向无缝平铺**，低对比、偏暗，保证战斗特效清晰。
- **版权安全**：以下名字和设定均为原创；厉寒沙与沈千钧的招牌招式已定稿为「铁索裂沙刀」「镇岳玄铁棍」（详见 `docs/stage6_huashan_masters.md`），**画面里不要出现任何招式名文字**。

## 二、Batch 1：横幅与立绘（`01_banner_and_portraits/`）
| 文件名 | 画幅 → 交付尺寸 | 内容 |
|---|---|---|
| `stage_banner.jpg` | 16:9 → 1280×720 | 关卡横幅：云海之上的华山绝顶论剑台，朝阳破云，古松与残剑碑，远处群山，史诗感，无文字 |
| `portrait_hs_1.png` | 1:1 → 512×512 | **纪沧溟（东）**：青衫负剑的东海隐士，玉簪束发，袖口绣海浪暗纹，背后一柄长剑，神情淡泊 |
| `portrait_hs_2.png` | 1:1 → 512×512 | **厉寒沙（西）**：披风沙大氅的独眼刀客，腰悬铁链重刀，一道刀疤贯穿左眼，神情冷峻 |
| `portrait_hs_3.png` | 1:1 → 512×512 | **段赤霄（南）**：赤金劲装的南疆拳师，指节戴赤铜指虎，肌肉结实，拳头周围有炽热气浪 |
| `portrait_hs_4.png` | 1:1 → 512×512 | **赫连霜（北）**：银狐裘披肩的北原枪客，手持寒铁长枪，枪尖结霜，眼神锐利，周身寒雾 |
| `portrait_mystic.png` | 1:1 → 512×512 | **神秘武者**：斗篷罩住面容、只露一线眼神和下颌的神秘高手，身形模糊带淡淡紫色气场，气势深不可测（登顶结局用） |

立绘提示词模板（人物半身像，暗色云雾背景）：
```text
2D Chinese wuxia anime character bust portrait (1:1), dark misty mountain-cloud background. [角色描述]. Crisp painterly ink-and-color game portrait, same series as the other stage boss portraits, NO text, NO watermark.
```

## 三、Batch 2：地面瓦片与场景物件（`02_ground_and_props/`）
**地面瓦片（4 张，1:1 → 512×512 JPG，无缝平铺）**：云海之上的古老青石论剑台，被风雨磨平的石板，缝隙里有一点青苔和薄雾，偏暗低对比。
- `tile_ground_1.jpg`：整块青石板；`tile_ground_2.jpg`：带细裂纹的石板；`tile_ground_3.jpg`：带剑痕的石板；`tile_ground_4.jpg`：边缘有薄雾和青苔的石板。

**场景物件（14 张，1:1 → 256×256 PNG，纯白底，3/4 俯视斜放单件）**：
`prop_stele`（刻满剑痕的石碑）· `prop_lantern`（古石灯笼）· `prop_pine`（崖边虬松）· `prop_sword_rock`（插在岩石里的断剑）· `prop_bell`（青铜古钟）· `prop_incense`（铜香炉，青烟袅袅）· `prop_drum`（战鼓）· `prop_banner`（青色论剑旗）· `prop_stone_lion`（石狮）· `prop_tripod`（青铜鼎）· `prop_rock_spire`（尖锐的山岩）· `prop_bamboo`（一丛竹子）· `prop_plum`（崖边红梅枝）· `prop_cloud`（一团低飘的云气）。

## 四、Batch 3：宗师行走精灵表（`03_boss_sprites/`，共 5 张）
**统一规范**：16:9 横向单排 **4 帧** 行走循环，角色面向右侧，脚底对齐同一水平线，帧间距均匀，纯白底，无网格线，Boss 体型比普通小怪大。→ 交付 1280×720 JPG。
| 文件名 | 角色 |
|---|---|
| `hs_1_walk.jpg` | 纪沧溟：青衫负剑，步态从容 |
| `hs_2_walk.jpg` | 厉寒沙：沙色大氅，拖着铁链重刀 |
| `hs_3_walk.jpg` | 段赤霄：赤金劲装，双拳握起，步伐沉稳 |
| `hs_4_walk.jpg` | 赫连霜：银狐裘，长枪斜持，步伐轻盈 |
| `mystic_walk.jpg` | 神秘武者：斗篷飘动，缓步而行（可选，现为程序画的剪影） |

模板（沿用第 5 关的写法）：
```text
2D Chinese wuxia ARPG game boss sprite sheet, single horizontal row of 4 walking animation frames facing right, evenly spaced, feet aligned on a straight horizontal baseline, isolated on pure solid white #FFFFFF background. [角色描述]. Clean crisp hand-painted ink-outline game sprite, NO grid lines, NO text, NO shadow.
```

## 五、总数与建议顺序
- 横幅 1 + 立绘 5 + 瓦片 4 + 物件 14 + 精灵表 5 = **29 张**。
- 建议顺序：①先出 **4 张宗师立绘 + 横幅** 确认设定与氛围；②再出瓦片和物件；③最后出精灵表（立绘确认后，精灵才好保持同一个人）。
- 宗师的**攻击 / 蓄力 / 受击 / 死亡**条带这次暂不画：引擎在缺条带时回退到行走循环，第 5 关就是这样做的；以后想加再另写一份。

## 六、接入（我这边）
横幅 / 立绘 / 瓦片 / 物件放 `assets/maps/huashan/`，精灵表登记进 `assets/enemies/meta.json`，把 `hs_1~hs_4` 的 `art` 字段从借用的素材改成新素材；地图的 `art.dir` 从借用的雁门改成华山自己的目录。
