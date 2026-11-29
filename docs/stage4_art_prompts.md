# 第四关「少林古刹·十八金银铜阵」美术素材制作计划书（Gemini 网页版 + Google Drive）

> **Google Drive 专属目录**：
> - **总目录**：`wuxia-survivor-stage4-tongren` → https://drive.google.com/drive/folders/1Y5ZgQRKH5MG8Azp1rlKoexUeNC_raBLE
> - **第一批（横幅 + 4 张 Boss 立绘）**：`wuxia-survivor-stage4-tongren/01_banner_and_portraits` → https://drive.google.com/drive/folders/1YDJyx5cGgg3v9D_7kknb59Er9VKl_43e
> - **第二批（4 张地面瓦片 + 8 个古刹摆件）**：`wuxia-survivor-stage4-tongren/02_ground_and_props` → https://drive.google.com/drive/folders/1WISFcehb1iSf2zQYZcX0R5TwrJWC-lz4
> - **第三批（9 个角色 / 24 张序列帧 Sprite）**：`wuxia-survivor-stage4-tongren/03_enemy_sprites` → https://drive.google.com/drive/folders/1fObqBkoTqf76V-CaGdn-4dbPxM-3gCWU
>
> **使用方式**：
> 1. 下面所有素材已按**优先级**分成 3 批，每张图都附带**可直接复制给 Gemini 网页版的 Prompt**、建议文件名与最终尺寸。
> 2. **小技巧**：Gemini 网页版直接画在**纯白底（`pure solid white background #FFFFFF`）**上即可，生成完后把原图直接拖进上面对应的 **Google Drive 子文件夹**并告诉我一声，我直接从 Drive 拉取，用脚本帮你**自动抠透明通道、精准裁切对齐脚底、缩放成游戏标准尺寸并替换上线**，完全不用手动 PS！

---

## 全局画风规范（建议每次开新对话先发这段作为风格锚点）

```text
Art style anchor for a dark Chinese Wuxia action roguelite game:
Traditional Chinese ink-wash painting combined with refined Gongbi illustration and dark-gold atmospheric lighting. Rich warm bronze, aged crimson, oxidized copper, burnished silver, and sacred Buddha gold palette. Dramatic chiaroscuro lighting, crisp brushwork, painterly texture, NO modern elements, NO text, NO watermark, NO UI borders.
```

---

## 第一批（最高优先级 · 5 张）：关卡横幅 + 4 张 Boss 高清立绘

> 这 5 张图直接出现在**出征界面、Boss 登场电影横幅、剧情对话与图鉴**，替换后观感提升最大！

### 1. 关卡横幅：`assets/maps/tongren/stage_banner.jpg`
- **比例 / 目标尺寸**：`16:9`（最终裁为 `1376 × 768`，JPG）
- **构图注意**：左侧 35% 区域留出较暗的古刹廊影（游戏 UI 会在左侧叠放关卡标题与星级），右侧 65% 展示宏伟的古刹铜人巷与十八罗汉剪影。
- **Prompt**：
```text
Wide 16:9 cinematic Wuxia concept art of an ancient Shaolin temple courtyard at dusk ("Bronze-Silver-Gold Eighteen Luohan Array"). On the right side, towering crimson temple pillars, a massive glowing golden Buddhist bronze bell hanging in an ornate wooden pavilion, drifting incense smoke, and imposing silhouettes of bronze, silver, and golden martial statues standing in formation. The left third is darker atmospheric mist and shadowed temple eaves to leave clean negative space. Traditional Chinese ink-wash and Gongbi painterly style, warm bronze and sacred gold rim lighting against deep ink shadows, dramatic and solemn, no text, no watermark.
```

### 2. 一号小 Boss 立绘（铜臂罗汉）：`assets/maps/tongren/portrait_tr_mini_1.png`
- **比例 / 目标尺寸**：`1:1`（最终缩为 `384 × 384`，PNG）
- **角色设定**：3:40 登场，厚重古铜色铁臂武僧，力大无穷、震地破甲。
- **Prompt**：
```text
1:1 square character bust portrait of a fierce Shaolin Bronze-Armed Luohan warrior monk ("铜臂罗汉"), Chinese Wuxia dark ink-wash and Gongbi illustration. Muscular bald monk with stern weathered face, heavy oxidized bronze metallic forearms and gauntlets etched with Buddhist runes, tattered ochre-brown kasaya robe, iron prayer beads around neck, faint bronze dust and embers swirling in dark temple background. Dramatic warm bronze rim light, rich painterly brushwork, centered head-and-shoulders composition, no text, no watermark.
```

### 3. 二号小 Boss 立绘（银链尊者）：`assets/maps/tongren/portrait_tr_mini_2.png`
- **比例 / 目标尺寸**：`1:1`（最终缩为 `384 × 384`，PNG）
- **角色设定**：7:20 登场，身法诡谲、挥舞寒光银链的瘦长武僧。
- **Prompt**：
```text
1:1 square character bust portrait of a cold, agile Shaolin Silver-Chain Venerable monk ("银链尊者"), Chinese Wuxia dark ink-wash and Gongbi illustration. Gaunt sharp-featured monk with piercing pale eyes, wearing dark slate-grey monastic robes with silver pauldrons, gleaming silver iron chains wrapped around his arms and floating with cold blue-silver lightning sparks. Moonlit ancient temple shadows in background, crisp metallic silver rim lighting, centered head-and-shoulders composition, no text, no watermark.
```

### 4. 三号小 Boss 立绘（金身护法）：`assets/maps/tongren/portrait_tr_mini_3.png`
- **比例 / 目标尺寸**：`1:1`（最终缩为 `384 × 384`，PNG）
- **角色设定**：11:00 登场，通体鎏金护体、威严庄重的罗汉护法。
- **Prompt**：
```text
1:1 square character bust portrait of a majestic Shaolin Golden-Body Dharma Guardian ("金身护法"), Chinese Wuxia dark ink-wash and Gongbi illustration. Towering solemn warrior monk whose skin and heavy ornate chestplate gleam like burnished temple gold, crimson and gold silk kasaya draped over one shoulder, radiant golden halo of ancient Buddhist seal patterns glowing softly behind his head. Deep dark ink background with floating gold leaf embers, dramatic sacred golden lighting, centered head-and-shoulders composition, no text, no watermark.
```

### 5. 关底大 Boss 立绘（戒怒魔僧）：`assets/maps/tongren/portrait_tr_boss.png`
- **比例 / 目标尺寸**：`1:1`（最终缩为 `384 × 384`，PNG）
- **角色设定**：15:00 关底霸主，堕入魔道的少林玄铁首座，身披破损赤金袈裟、周身玄铁佛珠与暗红业火缭绕，威压感拉满。
- **Prompt**：
```text
1:1 square character bust portrait of a terrifying fallen Shaolin Grandmaster boss ("戒怒魔僧"), Chinese Wuxia dark ink-wash and Gongbi illustration. Imposing wrathful bald warrior monk with glowing crimson-gold eyes, scarred brow with glowing iron-burn marks, massive dark black-iron Buddhist prayer beads wrapped around muscular shoulders, tattered crimson-and-gold kasaya fluttering in dark wind. Swirling black iron aura and blood-gold Buddhist seal fire in background, intense dramatic chiaroscuro lighting, intimidating final boss presence, centered head-and-shoulders composition, no text, no watermark.
```

---

## 第二批（场景升级 · 12 张）：地面瓦片 + 古刹装饰 Props

### A. 4 张古刹地面无缝瓦片（`1:1`，最终缩为 `128 × 128`）
> 生成时要求 **top-down 俯视角、无缝平铺、柔和低对比度（避免抢角色视觉焦点）**。

| 文件路径 | 材质内容 | Prompt |
| --- | --- | --- |
| `assets/maps/tongren/ground_0.png` | 古刹青灰石板地砖 | `Top-down seamless tileable 2D game ground texture of weathered dark grey Shaolin temple courtyard stone flagstones with subtle moss in cracks, muted low-contrast painterly Chinese ink style, flat even lighting, no shadows, no text.` |
| `assets/maps/tongren/ground_1.png` | 磨损裂纹青砖 + 落叶 | `Top-down seamless tileable 2D game ground texture of aged temple grey stone tiles with fine hairline cracks and a few scattered dry autumn golden leaves, muted painterly Wuxia style, flat even lighting, no text.` |
| `assets/maps/tongren/ground_2.png` | 镶嵌暗金铜纹石板 | `Top-down seamless tileable 2D game ground texture of ancient dark temple slate inlaid with subtle tarnished bronze geometric Buddhist line carvings, muted low-contrast painterly style, flat lighting, no text.` |
| `assets/maps/tongren/ground_3.png` | 夯土石阶与香灰石面 | `Top-down seamless tileable 2D game ground texture of dark temple courtyard stone dusted with pale incense ash and worn gravel patches, muted painterly Chinese ink-wash style, flat lighting, no text.` |

### B. 8 个古刹场景摆件 Props（`3:4` 或 `1:1`，**纯白底 `#FFFFFF`**，我来抠图并缩放）

| 文件路径 | 目标尺寸 | 物件 | Prompt |
| --- | --- | --- | --- |
| `assets/maps/tongren/props/ancient_pine.png` | `236×213` | 古刹苍松 | `2D top-down 3/4 oblique view Wuxia game prop: gnarled ancient Shaolin temple pine tree with dark ink bark and rich deep-green needle clusters, Chinese Gongbi painterly style, isolated on pure solid white background #FFFFFF, no ground shadow, no text.` |
| `assets/maps/tongren/props/bell_stand.png` | `179×236` | 古钟木架（含青铜古钟） | `2D 3/4 oblique view Wuxia game prop: ornate crimson timber bell pavilion stand holding a heavy oxidized bronze Buddhist temple bell etched with scriptures, Chinese painterly style, isolated on pure solid white background #FFFFFF, no ground shadow, no text.` |
| `assets/maps/tongren/props/bronze_ding.png` | `184×236` | 青铜三足香炉鼎 | `2D 3/4 oblique view Wuxia game prop: large ancient Chinese bronze three-legged temple incense burner cauldron (Ding) with subtle glowing embers inside, oxidized copper patina, painterly style, isolated on pure solid white background #FFFFFF, no ground shadow, no text.` |
| `assets/maps/tongren/props/red_pillar.png` | `123×236` | 古刹朱漆石基殿柱 | `2D 3/4 oblique view Wuxia game prop: weathered vermilion lacquered Shaolin temple wooden pillar with carved stone drum base and gold dragon ring trim, painterly style, isolated on pure solid white background #FFFFFF, no ground shadow, no text.` |
| `assets/maps/tongren/props/stone_lantern.png` | `126×236` | 寺院青石长明灯塔 | `2D 3/4 oblique view Wuxia game prop: ancient carved grey stone Chinese Buddhist courtyard lantern tower with warm amber flame glowing inside, painterly style, isolated on pure solid white background #FFFFFF, no ground shadow, no text.` |
| `assets/maps/tongren/props/stone_luohan.png` | `180×236` | 破损石雕罗汉像 | `2D 3/4 oblique view Wuxia game prop: weathered mossy stone statue of a martial Shaolin Luohan monk on a lotus pedestal, dignified and ancient, painterly style, isolated on pure solid white background #FFFFFF, no ground shadow, no text.` |
| `assets/maps/tongren/props/stone_stele.png` | `136×236` | 古刹功德石碑 | `2D 3/4 oblique view Wuxia game prop: weathered ancient Chinese stone stele tablet resting on a carved stone base with subtle worn calligraphy carvings, painterly style, isolated on pure solid white background #FFFFFF, no ground shadow, no text.` |
| `assets/maps/tongren/props/sutra_banner.png` | `156×236` | 暗金经幡旗杆 | `2D 3/4 oblique view Wuxia game prop: tall dark-wood temple banner pole hanging a tattered crimson and gold Buddhist sutra pennant fluttering slightly, painterly style, isolated on pure solid white background #FFFFFF, no ground shadow, no text.` |

---

## 第三批（战斗角色 Sprite 序列帧 · 共 9 个角色 / 24 张）

> **Sprite 生成铁律（非常重要！）**：
> - 所有角色必须 **全身（full body）**、**统一朝右（facing right）**、**2.5D 俯斜视角（3/4 top-down action RPG perspective）**、**纯白底（`pure solid white background #FFFFFF`）**、**无地面投影**。
> - **省力建议**：Gemini 网页版一次画 4~6 帧横向序列帧（Sprite Sheet）时，偶尔会出现帧间距不齐。**完全没关系！** 只要每张图里把 4 帧（或 6 帧）横向排成一排、互不粘连、大小一致，上传给我，我写脚本按连通域自动等分居中并对齐脚底高度！
> - 如果觉得 24 张太多，**优先只做下面带 ★ 的 9 张核心走路/待机+攻击图**，其余受击/死亡帧我可以帮你从原图无缝派生！

### A. 5 种小怪（每个角色：走路 4 帧 + 攻击 4 帧，共 10 张）

| 角色 | 文件名 | 帧数 & 单帧尺寸 | 角色外观 & Prompt 核心描述 |
| --- | --- | --- | --- |
| **黑衣武僧** ★ | `assets/enemies/tr_shami.png`（走）<br>`assets/enemies/tr_shami_attack.png`（攻） | `4 帧` × `176×176` | `Horizontal 4-frame 2D game sprite sheet (evenly spaced in 1 row, facing right, pure white background #FFFFFF, no shadows): agile Shaolin black-robed martial monk fighting barehanded, bald head, charcoal-black monastic robe with grey sash and cloth wraps on forearms. Chinese Wuxia painterly sprite style.`（走路加 `running/walking cycle`；攻击加 `palm strike attack cycle`） |
| **伏魔棍僧** ★ | `assets/enemies/tr_gun.png`（走）<br>`assets/enemies/tr_gun_attack.png`（攻） | `4 帧` × `176×176` | `Horizontal 4-frame 2D game sprite sheet (1 row, facing right, pure white background #FFFFFF, no shadows): Shaolin staff warrior monk wearing ochre-brown monastic robe and iron bracers, wielding a long hardwood-and-iron bo staff. Chinese Wuxia painterly sprite style.`（走路加 `charging forward walk cycle`；攻击加 `forward staff thrust attack cycle`） |
| **玄铁铜人** ★ | `assets/enemies/tr_tongren.png`（走）<br>`assets/enemies/tr_tongren_attack.png`（攻） | `4 帧` × `200×200` | `Horizontal 4-frame 2D game sprite sheet (1 row, facing right, pure white background #FFFFFF, no shadows): heavy bulky Shaolin Bronze Automaton Luohan ("玄铁铜人"), full-body oxidized dark bronze metallic statue monk with glowing amber eye slits and heavy bronze fists. Chinese Wuxia painterly sprite style.`（走路加 `heavy stomping walk cycle`；攻击加 `ground slam double-fist smash cycle`） |
| **流光银人** ★ | `assets/enemies/tr_yinren.png`（走）<br>`assets/enemies/tr_yinren_attack.png`（攻） | `4 帧` × `200×200` | `Horizontal 4-frame 2D game sprite sheet (1 row, facing right, pure white background #FFFFFF, no shadows): sleek agile Shaolin Silver Automaton Monk ("流光银人"), polished silver-steel metallic martial statue with glowing pale cyan eyes and silver chains trailing from wrists. Chinese Wuxia painterly sprite style.`（走路加 `swift gliding run cycle`；攻击加 `whipping silver chain slash cycle`） |
| **金刚金人** ★ | `assets/enemies/tr_jinren.png`（走）<br>`assets/enemies/tr_jinren_attack.png`（攻） | `4 帧` × `200×200` | `Horizontal 4-frame 2D game sprite sheet (1 row, facing right, pure white background #FFFFFF, no shadows): towering ornate Shaolin Golden Automaton Luohan ("金刚金人"), radiant burnished temple-gold metallic armored monk with crimson sash and heavy golden palm aura. Chinese Wuxia painterly sprite style.`（走路加 `imposing march cycle`；攻击加 `golden Buddha palm thrust cycle`） |

### B. 3 名小 Boss（每个角色：走路 4 帧 + 攻击 6 帧 + 死亡 4 帧，共 9 张）

| 角色 | 文件名 | 帧数 & 单帧尺寸 | 角色外观 Prompt |
| --- | --- | --- | --- |
| **铜臂罗汉** ★ | `assets/enemies/tr_mini_1.png`（4帧走）<br>`assets/enemies/tr_mini_1_attack.png`（6帧攻）<br>`assets/enemies/tr_mini_1_death.png`（4帧死） | `216×216` | 与立绘 2「铜臂罗汉」外观完全一致：强壮光头武僧、巨型古铜金属双臂护手、土黄破旧袈裟、铁佛珠，横排全身朝右、纯白底 `#FFFFFF`。 |
| **银链尊者** ★ | `assets/enemies/tr_mini_2.png`（4帧走）<br>`assets/enemies/tr_mini_2_attack.png`（6帧攻）<br>`assets/enemies/tr_mini_2_death.png`（4帧死） | `216×216` | 与立绘 3「银链尊者」外观完全一致：瘦长冷峻武僧、深灰僧袍配银甲肩、双臂缠绕寒光银链，横排全身朝右、纯白底 `#FFFFFF`。 |
| **金身护法** ★ | `assets/enemies/tr_mini_3.png`（4帧走）<br>`assets/enemies/tr_mini_3_attack.png`（6帧攻）<br>`assets/enemies/tr_mini_3_death.png`（4帧死） | `208×208` | 与立绘 4「金身护法」外观完全一致：高大威严鎏金护甲僧、朱红金边袈裟、背后微光佛环，横排全身朝右、纯白底 `#FFFFFF`。 |

### C. 关底大 Boss（戒怒魔僧 · 5 张序列帧）

| 文件名 | 帧数 & 单帧尺寸 | 动作 | Prompt 要点 |
| --- | --- | --- | --- |
| `assets/enemies/tr_boss.png` ★ | `4 帧` × `256×256` | 行走 / 威压迈步 | 与立绘 5「戒怒魔僧」外观完全一致：魁梧魔化少林首座、赤金破损袈裟、巨型玄铁佛珠缠肩、双目赤金、手持重型禅杖/玄铁掌气，横排 4 帧全身朝右、纯白底 `#FFFFFF`。 |
| `assets/enemies/tr_boss_windup.png` | `4 帧` × `256×256` | 蓄力预警 | 同角色：蓄力聚气、佛珠浮空旋转、袈裟翻飞的 4 帧序列。 |
| `assets/enemies/tr_boss_attack.png` ★ | `6 帧` × `256×256` | 重击挥斩 / 佛掌砸地 | 同角色：高举玄铁重掌/禅杖轰然下劈的 6 帧爆发序列。 |
| `assets/enemies/tr_boss_hurt.png` | `2 帧` × `256×256` | 受击后仰 | 同角色：受创后仰格挡的 2 帧序列。 |
| `assets/enemies/tr_boss_death.png` | `6 帧` × `256×256` | 战败倒地消散 | 同角色：跪倒、佛珠散落、倒地化墨烟的 6 帧序列。 |

---

## 交付方式（Google Drive 最省事流程）
1. 你在 Gemini 网页版按批生成（建议**先做第一批 5 张**，效果立竿见影！）。
2. 把原图直接拖进 Google Drive 对应的子文件夹：
   - 第一批 → `wuxia-survivor-stage4-tongren/01_banner_and_portraits`
   - 第二批 → `wuxia-survivor-stage4-tongren/02_ground_and_props`
   - 第三批 → `wuxia-survivor-stage4-tongren/03_enemy_sprites`
   （文件名照上面写，或标清角色名即可，不用手动抠图或切帧）
3. 告诉我「已经上传到 Drive 了」，我直接从 Google Drive 拉取，自动执行：**去白底抠图 → 智能对齐脚底与帧格 → 缩放到游戏精确尺寸 → 更新 `meta.json` → 校验并推送上线！**
