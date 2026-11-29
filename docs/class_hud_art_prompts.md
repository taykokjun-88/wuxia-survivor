# 《群侠千招》五套职业专属局内状态栏（缩小 / 展示）美术生成计划书

> **使用方式**：将下方每条 **Gemini Prompt** 直接复制到 Gemini 网页版生成，生成后按指定文件名上传到 Google Drive 文件夹 **`wuxia-survivor-class-hud`** 对应的子文件夹即可。上传完成后告诉我，我会自动下载、精准抠透明背景、裁切对齐并接入 `scripts/hud.gd`（同时大幅精简缩小模式尺寸与排版）。

---

## 一、设计规格与上传路径

| 模式 | 目标尺寸（游戏内渲染） | 建议生成比例 | 设计要点 | Google Drive 上传子文件夹 |
| :--- | :--- | :--- | :--- | :--- |
| **缩小模式（Compact）** | `264 × 112 px`（比现版高度压缩约 45%，极简精悍） | `16:9`（横向扁框，左右留白少） | 左侧留 `56×56` 圆形职业纹章区，右侧留干净深色半透明区域放血条/内力条/小图标，边框融入职业专属雕花与元素 | `01_compact_hud/` |
| **展示模式（Expanded）** | `284 × 440 px`（按 Tab 展开，完整展示招式/心法/九变） | `2:3`（竖向古风卷轴/令牌框） | 顶部华丽职业主题冠饰，四角精雕金属/玉石纹样，**中间大面积保持干净、低饱和、深墨半透明质感**，绝不遮挡文字阅读 | `02_expanded_hud/` |

### 统一画风规范（所有 10 张必须保持一致）
- **美术风格**：2D 高精国风武侠 ARPG UI 面板框（参考《黑神话：悟空》《逸剑风云决》《暖雪》UI 质感），精致手绘金属/玉石/宣纸暗纹边框，**纯白 `#FFFFFF` 背景（方便自动无损抠透明）**。
- **严禁出现任何文字、数字、字母、血条色块或图标内容**——画面中只画「空的状态栏装饰框与底板」，所有数值、血条、图标由游戏程序动态绘制在上面！

---

## 二、Batch 1：缩小模式状态栏（共 5 张 → 上传至 `01_compact_hud/`）

### 1. 武者 · 缩小状态栏 → `hud_compact_fist.png`
- **职业特色**：拳掌刚柔、劲力气旋、翠玉八卦云纹、古铜铆钉
- **Gemini Prompt**：
```text
2D Chinese wuxia ARPG game UI HUD status frame, compact horizontal nameplate layout (aspect ratio ~2.3:1), isolated on pure solid white #FFFFFF background. Martial artist (Fist & Palm master) theme: dark lacquer charcoal-jade translucent center panel, ornate brushed bronze and luminous emerald jade border, subtle carved Taiji cloud-scrolls and swirling qi wind motifs on the corners, an empty circular jade-rimmed emblem socket on the far left for a hero icon, clean uncluttered dark interior on the right for HP/MP bars. Crisp hand-painted indie game UI asset, rich metallic and jade shading, NO text, NO numbers, NO letters, NO health bars, NO icons inside.
```

### 2. 剑侠（常规）· 缩小状态栏 → `hud_compact_sword.png`
- **职业特色**：青霜剑意、寒铁剑格、银青云雷纹、轻盈流苏剑穗
- **Gemini Prompt**：
```text
2D Chinese wuxia ARPG game UI HUD status frame, compact horizontal nameplate layout (aspect ratio ~2.3:1), isolated on pure solid white #FFFFFF background. Elegant Wandering Swordsman theme: deep midnight-indigo slate center panel, slender forged silver-steel sword-guard (hilt) filigree border with pale frost-cyan glow accents, graceful sword-tassel accent on the right edge, an empty circular silver-rimmed emblem socket on the far left for a hero icon, clean uncluttered dark interior on the right for HP/MP bars. Crisp hand-painted indie game UI asset, refined metallic sheen, NO text, NO numbers, NO letters, NO health bars, NO icons inside.
```

### 3. 剑侠 · 无迹九变（专属）· 缩小状态栏 → `hud_compact_dugu.png`
- **职业特色**：九变真传、玄黑鎏金、水墨九剑星轨、无招胜有招的宗师气韵
- **Gemini Prompt**：
```text
2D Chinese wuxia ARPG game UI HUD status frame, compact horizontal nameplate layout (aspect ratio ~2.3:1), isolated on pure solid white #FFFFFF background. Supreme Swordmaster "Nine Variations (九变)" legendary theme: obsidian ink-black center panel with faint calligraphic brush-stroke texture, intricate antique gold and crimson-gold constellation border shaped like nine minimalist floating sword-tips / star-orbit arcs, an empty circular ornate gold-and-ink emblem socket on the far left with subtle nine-petal halo, a sleek slender bottom groove for nine glowing star dots, clean uncluttered dark interior on the right for HP/MP bars. Museum-grade hand-painted Chinese ink-and-gold game UI asset, NO text, NO numbers, NO letters, NO health bars, NO icons inside.
```

### 4. 刀客 · 缩小状态栏 → `hud_compact_blade.png`
- **职业特色**：霸刀刀魂、赤焰裂刃、黑铁锻打纹、灼金战甲铆钉
- **Gemini Prompt**：
```text
2D Chinese wuxia ARPG game UI HUD status frame, compact horizontal nameplate layout (aspect ratio ~2.3:1), isolated on pure solid white #FFFFFF background. Fierce Heavy-Saber Warrior (Blade master) theme: dark smoked iron center panel, rugged forged black-iron border with sharp saber-edge bevels, glowing crimson-amber ember cracks and burnished brass rivets, subtle flame-blade flourish on the right corner, an empty circular iron-and-flame emblem socket on the far left for a hero icon, clean uncluttered dark interior on the right for HP/MP bars. Crisp hand-painted indie game UI asset, bold aggressive silhouette, NO text, NO numbers, NO letters, NO health bars, NO icons inside.
```

### 5. 杨家将 · 缩小状态栏 → `hud_compact_spear.png`
- **职业特色**：忠烈枪棍、银金龙鳞甲片、红缨战旗纹、玄铁边饰
- **Gemini Prompt**：
```text
2D Chinese wuxia ARPG game UI HUD status frame, compact horizontal nameplate layout (aspect ratio ~2.3:1), isolated on pure solid white #FFFFFF background. Noble Song-dynasty General (Spear & Staff master) theme: dark gunmetal-navy center panel, stately silver-and-gold dragon-scale armor border with spearhead corner ornaments and a small crimson spear-tassel accent on the right edge, an empty circular armored gold-rimmed emblem socket on the far left for a hero icon, clean uncluttered dark interior on the right for HP/MP bars. Crisp hand-painted indie game UI asset, heroic imperial polish, NO text, NO numbers, NO letters, NO health bars, NO icons inside.
```

---

## 三、Batch 2：展示模式状态栏（共 5 张 → 上传至 `02_expanded_hud/`）

### 6. 武者 · 展示状态栏 → `hud_expanded_fist.png`
- **Gemini Prompt**：
```text
2D Chinese wuxia ARPG game UI vertical status panel frame (aspect ratio 2:3), isolated on pure solid white #FFFFFF background. Martial artist (Fist & Palm master) theme: tall dark charcoal-jade translucent panel with very clean, uncluttered, low-contrast interior for displaying game stats and skill lists; framed by ornate brushed bronze and luminous emerald jade borders, top crest featuring a subtle carved Taiji cloud-swirl medallion, delicate bronze corner brackets and faint ink-wash mountain mist along the very bottom edge. Crisp hand-painted indie game UI asset, NO text, NO numbers, NO letters, NO icons, NO bars inside.
```

### 7. 剑侠（常规）· 展示状态栏 → `hud_expanded_sword.png`
- **Gemini Prompt**：
```text
2D Chinese wuxia ARPG game UI vertical status panel frame (aspect ratio 2:3), isolated on pure solid white #FFFFFF background. Elegant Wandering Swordsman theme: tall deep midnight-indigo slate translucent panel with very clean, uncluttered, low-contrast interior for displaying game stats and skill lists; framed by slender forged silver-steel borders with pale frost-cyan accents, top crest shaped like a refined Chinese jian sword-guard with tiny cyan gem, delicate cloud-thunder scroll corners and twin hanging tassel ornaments at the bottom corners. Crisp hand-painted indie game UI asset, NO text, NO numbers, NO letters, NO icons, NO bars inside.
```

### 8. 剑侠 · 无迹九变（专属）· 展示状态栏 → `hud_expanded_dugu.png`
- **Gemini Prompt**：
```text
2D Chinese wuxia ARPG game UI vertical status panel frame (aspect ratio 2:3), isolated on pure solid white #FFFFFF background. Supreme Swordmaster "Nine Variations (九变)" legendary theme: tall obsidian ink-black translucent panel with very faint calligraphic ink-wash texture and a completely clean, uncluttered interior for displaying game stats and the nine sword variations; framed by breathtaking antique gold and crimson-gold borders, top crest featuring a mystical nine-sword constellation halo (nine tiny golden sword silhouettes arranged in a graceful arc), subtle golden star-map linework on the corners. Museum-grade hand-painted Chinese ink-and-gold game UI asset, NO text, NO numbers, NO letters, NO icons, NO bars inside.
```

### 9. 刀客 · 展示状态栏 → `hud_expanded_blade.png`
- **Gemini Prompt**：
```text
2D Chinese wuxia ARPG game UI vertical status panel frame (aspect ratio 2:3), isolated on pure solid white #FFFFFF background. Fierce Heavy-Saber Warrior (Blade master) theme: tall dark smoked-iron translucent panel with very clean, uncluttered, low-contrast interior for displaying game stats and skill lists; framed by rugged forged black-iron borders with beveled saber-blade edges, glowing crimson-amber ember seams, burnished gold rivets, and a fierce stylized flame-crested saber hilt ornament at the top center. Crisp hand-painted indie game UI asset, NO text, NO numbers, NO letters, NO icons, NO bars inside.
```

### 10. 杨家将 · 展示状态栏 → `hud_expanded_spear.png`
- **Gemini Prompt**：
```text
2D Chinese wuxia ARPG game UI vertical status panel frame (aspect ratio 2:3), isolated on pure solid white #FFFFFF background. Noble Song-dynasty General (Spear & Staff master) theme: tall dark gunmetal-navy translucent panel with very clean, uncluttered, low-contrast interior for displaying game stats and skill lists; framed by stately silver-and-gold dragon-scale armor borders, top crest featuring crossed silver spearhead and golden command-seal ornament with subtle crimson war-banner tassels, armored gold corner plates. Crisp hand-painted indie game UI asset, NO text, NO numbers, NO letters, NO icons, NO bars inside.
```

---

## 四、后续接入说明（上传完毕后由我自动完成）
1. 自动下载全部 10 张图，无损去除纯白底色（含封闭孔洞清理）并精准裁切至 `assets/ui/hud/`。
2. 全面重构 `scripts/hud.gd` 局内左上状态栏：
   - **缩小模式**高度压减至 **`112 px`**，左侧职业纹章 + 右侧紧致血/内条 + 小巧招式栏；
   - **无迹九变起手**专属显示 **「九变星印条」**（9 颗星印随层数逐步点亮，9/18/27 层变色破境）；
   - 按 **`[Tab]`** 平滑切换为对应职业的**展示模式**古风长卷底板。
