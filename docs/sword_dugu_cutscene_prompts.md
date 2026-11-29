# 《群侠千招》剑侠专属剧情「竹林夜悟 · 自创九变」电影分镜 CG 生成计划书

> **使用方式**：将下方 3 条英文 **Gemini Prompt** 复制到 Gemini 网页版生成（**必须选择 `16:9` 横屏比例**），按指定文件名上传至 Google Drive 文件夹 **`wuxia-survivor-sword-cutscene`**。上传后告诉我，我会自动下载、优化分辨率并接入 `assets/cutscenes/`，游戏内的 `cutscene.gd` 电影剧场会自动加载播放！

---

## 画风统一规范（3 张必须保持同一剑侠形象与月夜水墨基调）
- **人物统一**：同一位年轻白青长衫剑侠（束发、清俊沉静、腰佩古朴青钢长剑、衣袂飘逸）。
- **色调统一**：深夜月光蓝青 + 墨黑竹影 + 暖金/月白高光（底部 18% 画面尽量深沉留暗，方便游戏叠加 2.35:1 电影黑边与台词字幕）。
- **严禁出现任何文字、水印、对话气泡或 UI 边框**。

---

## 第 1 镜：月夜拭剑 → `sword_dugu_1.jpg`（或 `.png`）
- **剧情对应**：凯旋夜归，独坐竹溪畔青石拭剑，反思世间万招皆有定式破绽。
- **镜头动态**：游戏内将做「由远及近缓慢推镜」+ 漂浮萤火虫与微风竹叶粒子。
- **Gemini Prompt (`16:9`)**：
```text
Cinematic 16:9 widescreen 2D Chinese wuxia ink-wash painting anime CG illustration. Moonlit night beside a tranquil bamboo forest stream. A serene young male wandering swordsman in flowing pale-cyan and white hanfu robes with tied-up dark hair sits alone on a mossy dark boulder by the water, gently wiping his gleaming long steel jian sword with a cloth, deep in contemplation. Tall dark bamboo silhouettes sway in the mist under a luminous silver full moon, subtle reflections on the dark stream, faint golden fireflies drifting in the cool night air. Masterpiece painterly brushstrokes, atmospheric indigo-teal and ink-black palette, darker bottom edge for cinematic subtitles, NO text, NO watermark, NO UI.
```

---

## 第 2 镜：九叶浮溪 → `sword_dugu_2.jpg`（或 `.png`）
- **剧情对应**：山风骤起，九片竹叶飘落急流盘旋却互不相撞，剑侠并指虚划，胸中剑意贯通「无招胜有招，一念生九变」。
- **镜头动态**：游戏内将做「微幅横移 + 放大特写」+ 溪面星光与落叶粒子。
- **Gemini Prompt (`16:9`)**：
```text
Cinematic 16:9 widescreen 2D Chinese wuxia ink-wash painting anime CG illustration. Dramatic close-up composition over a dark moonlit mountain stream. Nine luminous emerald-and-silver bamboo leaves float and swirl in a graceful vortex on the rippling dark water without colliding, each leaf leaving a faint golden-cyan calligraphy trail on the surface. In the background reflection and soft bokeh, the young male swordsman in pale-cyan robes raises two fingers in a sword-mudra gesture, eyes glowing softly with sudden enlightenment as nine faint golden star-lines connect the swirling leaves. Breathtaking Chinese ink-wash and gold-leaf aesthetic, deep indigo-black water, NO text, NO watermark, NO UI.
```

---

## 第 3 镜：一剑破空 → `sword_dugu_3.jpg`（或 `.png`）
- **剧情对应**：拔剑试演九变剑意，九道无形剑气划破竹林夜空，飘叶尽数一分为二，竹身却毫发无损——「无迹九变剑」自悟成型！
- **镜头动态**：游戏内将做「爆发闪白 + 9 道金色剑芒划屏 + 轻微震屏 + `dugu_awaken` 剑鸣 + 朱红印章落款」。
- **Gemini Prompt (`16:9`)**：
```text
Cinematic 16:9 widescreen 2D Chinese wuxia ink-wash painting anime CG illustration, epic climax shot. In the moonlit bamboo forest, the young male wandering swordsman in flowing pale-cyan and white robes leaps mid-air in a breathtaking sword-draw stance, releasing nine radiant ink-and-gold sword-qi arcs that slash across the night sky in a majestic fan. Countless falling bamboo leaves are cleanly sliced in half mid-air by shimmering cyan-gold trails while the towering bamboo stalks behind remain completely untouched. Dynamic motion, dramatic moonlight backlighting, glowing golden sparks and ink-wash shockwaves, museum-grade Chinese wuxia key visual, NO text, NO watermark, NO UI.
```
