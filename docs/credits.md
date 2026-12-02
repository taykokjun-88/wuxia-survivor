# 素材来源与致谢

> 游戏内致谢页的内容来自 `data/credits.json`，本文与它保持一致；音频逐文件清单见 [`audio_audit_report.md`](audio_audit_report.md)（由 `tools/audit_audio.py` 生成）。2026-12-01 更新。

## 背景音乐（assets/bgm，游戏里用的是 ogg 版本）
全部按 CC BY 4.0（https://creativecommons.org/licenses/by/4.0/）登记，需署名。

| 场景 | 文件 | 曲目 | 作者 / 来源 |
|---|---|---|---|
| 登录界面 | `login.ogg` | Imperial China Cinematic | Shane Ivers (https://www.silvermansound.com) |
| 小镇 | `town.ogg` | Guzheng City | Kevin MacLeod (https://incompetech.com) |
| 黑风寨 | `black_wind.ogg` | Asian Drums | Kevin MacLeod |
| 赤焰巅 | `guangming.ogg` | Wuxia3 | PeriTune (https://peritune.com/blog/2021/05/22/wuxia3/) · CC BY 4.0（2026-12-02 核查确认，与 Wuxia / Wuxia2 同源同条款） |
| 海棠屿 | `taohua.ogg` | Eastern Thought | Kevin MacLeod |
| 少林古刹（十八金银铜阵） | `tongren.ogg` | Wuxia2 | PeriTune |
| 北疆雁门关 | `yanmen.ogg` | Wuxia | PeriTune |
| 华山之巅 | `huashan.ogg` | The Fall Of Heroes | Shane Ivers |
| 小 Boss | `boss.ogg` | Boss Fight | Alexander Nakarada (https://creatorchords.com) |
| 大 Boss | `final_boss.ogg` | The Great Battle | Alexander Nakarada |

**核查记录（2026-12-02，老板拍板方案 A）**：三首 PeriTune 曲目（`yanmen.ogg`《Wuxia》2018-06-24、`tongren.ogg`《Wuxia2》2018-10-13、`guangming.ogg`《Wuxia3》2021-05-22）均发布于 2026-03 之前，据 PeriTune 官网条款页（https://peritune.com/about/）及 2026-03-01 公告（https://peritune.com/blog/2026/03/01/terms-update/），三曲同源同条款，继续适用 CC BY 4.0，商用安全，署名即可。

## 音效（assets/sfx，共 123 个）
| 数量 | 来源 | 许可 |
|---:|---|---|
| 116 | 项目作者使用 AI 工具生成（Google Gemini），经 `tools/process_sfx_v2.py` 裁尾与响度处理 | AI 生成内容 |
| 6 | Kenney — RPG Audio (https://kenney.nl)：脚步声与选卡翻页 | CC0 1.0 |
| 1 | 项目原创程序合成：回血玉磬音 `pickup_heal.wav` | 原创 |

早期的 freesound 采样（含 CC BY-NC 来源）已全部移除，`tools/audit_audio.py` 发现 NC 文件会让测试失败。AI 音效平台的商用条款收费发售前需再确认；音效还没有人耳听验收。

## 字体
- 霞鹜文楷（LXGW WenKai），SIL Open Font License 1.1（字库已裁剪，许可全文见 `assets/fonts/OFL.txt`）。裁剪版属修改版，对外展示的字体主名是否受 Reserved Font Name 限制，待核实。

## 美术与 AI
- 像素精灵、立绘、封面、结算插画、图标、特效、建筑：由项目作者使用 AI 工具生成（Google Gemini）。
- 游戏内部分文字由 AI 参与撰写（Claude），并经作者修改。
- Steam 上架时的 AI 内容申报依据是公司仓库的 AI 内容登记表。

## 引擎
- Godot Engine (godotengine.org/license)，MIT License。Copyright (c) 2014-present Godot Engine contributors; Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

## 查证记录
- 背景音乐中登录、小镇、黑风寨、赤焰巅、海棠屿、小 Boss 六首的署名与条款：2026-11-22 由 Gemini 按官方页面核对，**没有独立复核**。
- 其余四首（第 4~6 关与现在的大 Boss 曲）：按 2026-11-29 接入时的登记，仓库里没有单独的查证记录。
- 2026-12-01 更新本文时**没有联网核对**任何条款。收费发售前应逐首上官网核对并截图存档。
