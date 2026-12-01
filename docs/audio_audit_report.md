# 音频版权与体积审计报告（C 线）

> 由 `python3 tools/audit_audio.py --write-report` 自动生成，请勿手改；要改内容请改脚本里的清单。
> 脚本只核对「文件是否登记、登记的许可状态」，不联网核对官网条款，也不试听。

## 一、核心结论
- **BGM 共 10 首（26.02 MB）**：CC BY 4.0 10 首；状态非 OK：`guangming.ogg`（WARN-Commercial）；另有 **1 项待确认**（见第四节，`--strict` 通过不代表这些已落实）。
- **SFX 共 123 个（19.69 MB）**：Google Gemini SFX v2（经 process_sfx_v2.py 处理） 116 个（AI-Gemini）、Kenney — RPG Audio 6 个（CC0）、项目原创程序合成（五声玉磬） 1 个（Original-CC0）。
- **门禁**：未登记文件 0 个、CC BY-NC 文件 0 个、错误 0 条、告警 1 条。
- **体积**：以上是仓库源文件大小（音效中双声道 WAV 116 个）；导出包里实际占多少取决于 Godot 导入设置，以实际导出包为准。

## 二、BGM 逐首清单（10 首）
| 文件 | 大小 | 来源 / 曲目 | 许可 | 状态 | 处理建议 |
|---|---:|---|---|---|---|
| `assets/bgm/black_wind.ogg` | 1.29 MB | Kevin MacLeod — Asian Drums | CC BY 4.0 | **OK** | 保留，需署名 |
| `assets/bgm/boss.ogg` | 1.00 MB | Alexander Nakarada — Boss Fight | CC BY 4.0 | **OK** | 保留，需署名 |
| `assets/bgm/final_boss.ogg` | 3.63 MB | Alexander Nakarada — The Great Battle | CC BY 4.0 | **OK** | 已替换原 CC BY-SA 曲目，纯 CC BY 4.0 商用安全 |
| `assets/bgm/guangming.ogg` | 2.95 MB | PeriTune — Wuxia3 | CC BY 4.0 | **WARN-Commercial** | 老板确认换曲前保持告警；需署名；另见「待确认事项」 |
| `assets/bgm/huashan.ogg` | 2.75 MB | Shane Ivers — The Fall Of Heroes | CC BY 4.0 | **OK** | CC BY 4.0 商用安全，需署名 |
| `assets/bgm/login.ogg` | 2.24 MB | Shane Ivers — Imperial China Cinematic | CC BY 4.0 | **OK** | 保留，需署名 |
| `assets/bgm/taohua.ogg` | 3.83 MB | Kevin MacLeod — Eastern Thought | CC BY 4.0 | **OK** | 保留，需署名 |
| `assets/bgm/tongren.ogg` | 4.38 MB | PeriTune — Wuxia2 | CC BY 4.0 | **OK** | 2018 年发布，CC BY 4.0 商用安全，需署名 |
| `assets/bgm/town.ogg` | 1.15 MB | Kevin MacLeod — Guzheng City | CC BY 4.0 | **OK** | 保留，需署名 |
| `assets/bgm/yanmen.ogg` | 2.79 MB | PeriTune — Wuxia | CC BY 4.0 | **OK** | 2018 年发布，CC BY 4.0 商用安全，需署名 |

## 三、SFX 分类汇总（123 个）
| 来源 | 数量 | 大小 | 许可 | 状态 | 文件 |
|---|---:|---:|---|---|---|
| Google Gemini SFX v2（经 process_sfx_v2.py 处理） | 116 | 19.54 MB | AI-Gemini | **OK** | `armor_break_1.wav` 等 |
| Kenney — RPG Audio | 6 | 0.13 MB | CC0 | **OK** | `card_pick_1.wav`、`card_pick_2.wav`、`footstep_1.wav`、`footstep_2.wav`、`footstep_3.wav`、`footstep_4.wav` |
| 项目原创程序合成（五声玉磬） | 1 | 0.01 MB | Original-CC0 | **OK** | `pickup_heal.wav` |

## 四、待确认事项与剩余动作
1. `assets/bgm/guangming.ogg`：老板 2026-11-30 告知此曲已换，但仓库里的文件自 2026-11-22（提交 `9cd7489`）加入后没有改动过。许可记录也有出入：登记为 CC BY 4.0；11-22 查证记「若将来收费发售需对音频加密打包」，而 `export_presets.cfg` 三个导出预设均为 `encrypt_pck=false`。2026-12-01 未联网核对 PeriTune 官网条款。
2. [告警] 待处理商用风险 BGM: assets/bgm/guangming.ogg (PeriTune — Wuxia3 — CC BY 4.0)
3. 【老板】试听 116 个 AI 生成音效，记下不满意的音效名（可按类型重做 / 调响度）。
4. 发版前跑 `python3 tools/audit_audio.py --strict`，确认 0 错误 0 告警。
