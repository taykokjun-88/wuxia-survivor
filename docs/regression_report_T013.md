# main 全套回归测试与网页包体积复核报告（T013）

- **测试人**：铁面（`tester`）
- **测试日期**：2026-12-01（初版测 `8c791c1`，本交付版已同步复核至最新 `main`）
- **被测提交**：`59b40a5`（`origin/main` 最新提交，已含 T005/T006/T003/T007 及后续合并的 T024 天赋布局、T027 震屏冷却、T030 奥义立绘停留、T034 版权文案清查、T031 九变连击微调；相对 `8c791c1` 增量 25 文件，均为代码/JSON/文档，无新增图音资源）
- **参考 CI 运行**：GitHub Actions Run `46498940301`（`main` 分支，提交 `59b40a5`，workflow `Deploy web build to GitHub Pages`，2026-12-01 03:46–04:06 CST 全部 5 个 Job 绿灯并已部署线上；同提交 `claude/confident-dirac-vholjn` 触发的 Run `46498939925` 被并发组取消，见 BUG-T013-04）
- **测试环境说明**：本机 Windows 仅装有 Python 3.15 与 Git，未安装 Godot 4.4 与 Node.js；音频版权审计、静态资源/JSON 完整性核查、`sim_test.gd` 入口覆盖度审计及线上 `index.pck` 字节级核查在本机完成，Godot 无头与 Node 后端单测以 Run `46498940301` 为依据。

---

## 一、一句话结论

**不通过（NO-GO）。** 虽然 `main`（`59b40a5`）的 CI Run `46498940301` 全部 5 个 Job 绿灯，但复核发现两项 **P1 级阻塞问题**（以及 3 项 P2/P3 问题）：

1. **网页包体积严重超标（FAIL）**：线上实测最新 `index.pck`（`59b40a5`）为 **106.71 MiB（111.89 MB / 111,892,976 B）**，超出 V1.0 出口标准（`≤ 70 MB`）**+36.71 MiB（+52.4%）**；`export/web` 未压缩总计 **148.73 MiB（155.95 MB）**，gzip 传输 **113.59 MiB（119.11 MB）**，CI `github-pages` 产物（Artifact `15418392519`）**113.40 MiB（118.91 MB）**。
2. **默认全套回归测试漏跑 8 个关键测试函数（FAIL）**：`tests/sim_test.gd`（L120–134）在默认 `TEST_ONLY=""` 时**跳过**了装备界面（`gearui`）、20 件传说武器（`legend`）、DLC/版本开关（`edition`）、第 6 关华山之巅（`huashan`）与雁门 4 项回归（`yanmen`）。也就是说，这些标着「测试中，未验证」的提交**至今仍未被 CI 自动化门禁验证**。

---

## 二、全套测试执行明细（提交 `59b40a5`）

### 2.1 自动化流水线与本机实测项

| 测试项 | 执行方式 | Run / Job ID | 耗时 / 规模 | 结果 | 说明 |
|---|---|---|---|---|---|
| 音频版权审计 (`tools/audit_audio.py`) | 本机 + CI | Job `142131319107` | 15s（10 BGM 26.02 MB / 123 SFX 19.69 MB） | **通过** | 0 错误、0 告警，无未登记文件、无 CC BY-NC（另有脚本备注/模板过期见 BUG-T013-05，已并入 T016） |
| 后端单测 (`backend/test/backend.test.js`) | CI (Node 22) | Job `142131319107` | 同上（38 用例 × plain/smart） | **通过** | 含 DLC 校验、华山 10 级开局、装备/强化/分地图榜等 |
| Godot 无头全套 (`tests/sim_test.tscn`) | CI (Godot 4.4.1) | Job `142131318247` | 17m 53s（执行 60/72 函数） | **部分通过（漏跑 8 项）** | 默认分支跑了 60 个函数（含新增 `_talent_layout_test`、`_shake_test`、`_ult_cutin_test` 及 `_layout_test`、`_font_coverage_test`），但漏跑 8 个回归测试，见 BUG-T013-02 |
| 前后端天赋交叉 (`talent_dump` → `talent_cross.js`) | CI | Job `142131318247` → `142142781340` | 13s（artifact `15419831176`, 3,575 B） | **通过** | 客户端合法天赋方案后端全部认可 |
| Web 导出与 GitHub Pages 部署 | CI (Godot 4.4.1) | Job `142142943858` / `142143918606` | 1m 27s + 10s | **导出成功 / 体积不达标** | `index.pck` = 106.71 MiB，超 70 MB 上限，见第三节 |
| 静态资源与 JSON 完整性核查 | 本机 Python | — | 全仓库扫描（44 JSON / 174 `res://` 引用） | **通过** | 44/44 JSON 语法合法；`scripts/`/`scenes/`/`data/` 中 0 条断链 `res://`；256/256 天赋图标、160/160 职业装备图齐全 |
| 网页端到端测试 (`tests/e2e/run.sh`) | — | — | 未纳入 `pages.yml` | **未跑** | 由 T018 专项负责 |

### 2.2 `main` 上标着「测试中，未验证」及近期合并重点改动核验状态

| 改动模块 | 代表提交 | 对应测试 | Run `46498940301` 实况 | 结论 |
|---|---|---|---|---|
| 固定地图与寻路流场（1~5 关） | `ae9d679`, `3861ced` | `sim_test._layout_test`（L128 `only == "" or only == "layout"`） | **已跑并通过** | ✅ 已验证（5 关布局校验 + 疆界/碰撞/刷怪/绕墙寻路） |
| 天赋树界面改版、皮肤、256 图标与 T024 布局修复 | `6c9a867`, `0981e13`, `7a6cf8f` | `_talent_grid_ui_test`（L37）+ `_talent_layout_test`（L38）+ 256 图标核对 | **已跑并通过** | ✅ 已验证（含悬停不跳动、720p 高度与说明行数断言） |
| 普通武器/九式/轻功 56 图标 & T034 改名后字库 | `25dc5e8`, `35e31b3`, `42b2d75` | `_font_coverage_test`（L78）+ 图标存在性核对 | **已跑并通过** | ✅ 缺字与路径已验证 |
| T027 震屏冷却 / T030 奥义立绘停留 / T031 九变连击 | `7a6cf8f`, `e252ceb`, `59b40a5` | `_shake_test`（L73）+ `_ult_cutin_test`（L74）+ `_dugu_test`（L55） | **已跑并通过** | ✅ 已验证 |
| 装备界面改版（纸娃娃/锁定/一键最优） | `0f02ac6`, `e2c2cfb` | `sim_test._gear_ui_test`（L120 `if only == "gearui"`） | **CI 未执行** | ❌ **未验证**（被 `sim_test.gd` 跳过） |
| 20 件传说武器独门词条 + 160 防具图 | `63839e0`, `4da5cb7`, `db0215d` | `sim_test._legendary_test`（L122 `if only == "legend"`） | **CI 未执行** | ❌ **未验证**（160 PNG 已存在，战斗词条未跑） |
| 商业版本 / DLC 持有开关 | `37cc7ad` | 后端 DLC 单测（已过）+ `sim_test._edition_test`（L124 `if only == "edition"`） | **后端已过 / 客户端未执行** | ⚠️ **客户端未验证** |
| 第 6 关华山之巅（论剑/结局/正式美术） | `cf23f5f`, `98a815f`, `bb25792` | 后端华山单测（已过）+ `sim_test._huashan_test`（L126 `if only == "huashan"`） | **后端已过 / 客户端未执行** | ⚠️ **客户端未验证** |
| 雁门援军 / 真伤 / 友军牵绳 / 防剧透 | `4018255`, `6a7d47b`, `83c51a3` | `sim_test._yanmen_*_test`（L130 `if only == "yanmen"`） | **CI 未执行**（仅 T005 时跑过旧版） | ⚠️ **`59b40a5` 上未复跑** |

---

## 三、网页包体积复核（FAIL：超 70 MB 上限）

### 3.1 实测体积总览（线上部署 `https://taykokjun-88.github.io/wuxia-survivor/`，提交 `59b40a5`，`Last-Modified: 2026-12-01 04:06:37 CST`）

| 文件 / 指标 | 未压缩大小 | Gzip 传输大小 | 对比 70 MB 门槛 |
|---|---:|---:|---|
| **`index.pck`** | **111,892,976 B（106.71 MiB / 111.89 MB）** | **109,401,296 B（104.33 MiB / 109.40 MB）** | ❌ **超标 +36.71 MiB（+52.4%）** |
| `index.wasm` | 43,699,190 B（41.67 MiB / 43.70 MB） | 9,604,334 B（9.16 MiB / 9.60 MB） | Godot 4.4 Web 引擎运行时 |
| `index.js` | 317,142 B（0.30 MiB） | 80,948 B（0.08 MiB） | — |
| `index.html` + worklet + icons | 40,672 B（0.04 MiB） | 25,968 B（0.02 MiB） | — |
| **`export/web` 整包合计** | **155,949,980 B（148.73 MiB / 155.95 MB）** | **119,112,546 B（113.59 MiB / 119.11 MB）** | ❌ 严重超标 |
| CI `github-pages` Artifact (`15418392519`) | **118,912,115 B（113.40 MiB / 118.91 MB）** | — | — |

### 3.2 体积增长轨迹（CI 历史 `github-pages` 产物）

| CI Run ID | 提交 | 产物大小 | 增量 | 引入内容 |
|---|---|---:|---:|---|
| `46341336094` | `ee1da02` | 90.28 MiB | 基线（已超 70 MB） | 天赋树/重画美术/10 首 BGM 接入后 |
| `46356704517` | `db0215d` | 99.78 MiB | +9.50 MiB | 256 张天赋图标 + 176 张装备图标 |
| `46360455809` | `0981e13` | 110.47 MiB | **+10.69 MiB** | 44 张天赋界面职业皮肤与 12 张 JPG 系背景 |
| `46363840439` | `25dc5e8` | 111.10 MiB | +0.63 MiB | 56 张武器/九式/轻功图标 |
| `46367714597` | `1b77df5` | 113.15 MiB | +2.05 MiB | 华山之巅正式美术（`bb25792`）+ 地图布局 |
| `46422502807` | `8c791c1` | 113.40 MiB | +0.25 MiB | 3 张未接入的黑风寨样板图（`zone_art_samples/`） |
| `46498940301` | `59b40a5` | **113.40 MiB** | +0.00 MiB（`+1,264 B`） | T024/T027/T030/T034/T031（仅代码/JSON/文档，体积未治理） |

### 3.3 `index.pck` 内部精确拆解（直接解析 PCK v2 目录表 + `59b40a5` 全量 `.import` 复核）

> 说明：`8c791c1..59b40a5` 未增删或重导任何贴图与音频资源（本机已复核 `59b40a5` 全部 `.import`：`.jpg mode=0` 仍为 34 张 9.79 MiB、`.jpg mode=1` 7 张 3.15 MiB、`.png mode=1` 327 张 37.28 MiB、`.png mode=0` 717 张 42.89 MiB（含排除源图外进包的 701 张）），以下 PCK 净荷构成对 `59b40a5` 依然精确成立（总净荷 106.46 MiB + 目录头 0.23 MiB）。

| 类别 | `compress/mode` | 文件数 | 磁盘原图大小 | PCK 实际占用 | 压缩比 / 膨胀比 |
|---|---|---:|---:|---:|---|
| PNG 贴图（**无损**） | `0` (Lossless) | 701 | 38.02 MiB | **29.73 MiB** | 0.78× |
| JPG 贴图（**误用无损**） | `0` (Lossless) | 34 | 9.79 MiB | **28.34 MiB** | **2.89×（反向膨胀 +18.55 MiB！）** |
| BGM 音频 (`.ogg`) | default | 10 | 26.02 MiB | **26.72 MiB** | 1.03× |
| PNG 贴图（有损 WebP） | `1` (Lossy) | 327 | 37.28 MiB | **12.03 MiB** | 0.32× |
| SFX 音效 (`.wav`) | `2` (QOA/ADPCM) | 123 | 19.69 MiB | **4.02 MiB** | 0.20×（已高压缩） |
| 字体 (`.ttf`) | default | 2 | 3.49 MiB | **2.51 MiB** | 0.72× |
| JPG 贴图（有损 WebP） | `1` (Lossy) | 7 | 3.15 MiB | **1.28 MiB** | 0.41× |
| 脚本 / JSON / 杂项 / 泄露文件 | — | 1,351 | — | **1.83 MiB** | 含 `zone_art_samples` 0.26 MiB 与 `backend/*.json` |

**膨胀最严重的目录 TOP 11（对比同项目早期有损目录）：**

| 目录 | 文件数 | 压缩模式 | 磁盘原大小 | PCK 实际占用 | 膨胀/压缩比 |
|---|---:|---|---:|---:|---:|
| `assets/ui/screens/` | 11 JPG | `mode=0` 无损 | 5.21 MiB | **10.33 MiB** | **1.98×**（`title_cover.jpg` 339 KiB → 1,432 KiB） |
| `assets/ui/talent_bg/` | 12 JPG | `mode=0` 无损 | 1.96 MiB | **8.96 MiB** | **4.58×**（单张 ~170 KiB → ~800 KiB！） |
| `assets/icons/talents/` | 256 PNG | `mode=0` 无损 | 7.17 MiB | **6.17 MiB** | 0.86× |
| `assets/ui/ult_cutin/` | 5 JPG + 5 PNG | `mode=0` 无损 | 3.08 MiB | **5.94 MiB** | **1.93×** |
| `assets/ui/skin/` | 28 PNG | `mode=0` 无损 | 4.13 MiB | **3.44 MiB** | 0.83× |
| `assets/maps/huashan/` | 23 PNG + 1 JPG | `mode=0` 无损 | 3.80 MiB | **3.27 MiB** | 0.86× |
| `assets/icons/gear_items/` | 160 PNG | `mode=0` 无损 | 3.66 MiB | **2.95 MiB** | 0.81× |
| `assets/ui/hud/` | 10 PNG | `mode=0` 无损 | 3.68 MiB | **2.60 MiB** | 0.71× |
| `assets/maps/yanmen/` | 11 PNG + 1 JPG | `mode=0` 无损 | 2.63 MiB | **2.47 MiB** | 0.94× |
| `assets/cutscenes/` | 3 JPG | `mode=0` 无损 | 0.59 MiB | **2.23 MiB** | **3.75×** |
| `assets/maps/tongren/` | 16 PNG + 1 JPG | `mode=0` 无损 | 2.05 MiB | **2.12 MiB** | 1.03× |
| *对照：`assets/maps/guangming/`* | *25 PNG + 1 JPG* | *`mode=1` 有损* | *2.95 MiB* | ***0.65 MiB*** | ***0.22×*** |
| *对照：`assets/maps/taohua/`* | *24 PNG + 1 JPG* | *`mode=1` 有损* | *2.67 MiB* | ***0.62 MiB*** | ***0.23×*** |

**根因与减重测算（供制作人派工参考）：**
1. **将 34 张 `mode=0` 的 JPG 改为 `mode=1`（Lossy WebP 0.75~0.8）**：28.34 MiB → ~4~5 MiB，立省 **~23~24 MiB**。
2. **将上述新增大批量 PNG（`icons/talents`、`icons/gear_items`、`ui/skin`、`ui/hud`、`maps/huashan|yanmen|tongren` 等）统一改为 `mode=1`**：29.73 MiB → ~10~14 MiB，再省 **~15~19 MiB**。
3. **BGM 统一码率至 96 kbps**（目前 `tongren`/`final_boss`/`yanmen`/`huashan` 4 首为 160 kbps 共 13.55 MiB，`taohua`/`guangming` 2 首为 128 kbps 共 6.78 MiB，其余 4 首已是 96 kbps）：可再省约 **~7 MiB**。
4. 仅完成第 1+2 项即可把 `index.pck` 从 **106.71 MiB 压回 ~63~68 MiB**（达标 ≤ 70 MB），叠加第 3 项可压至 **~56~61 MiB**，为后续黑风寨/赤焰巅等分区美术留出充足余量。

---

## 四、Bug 单清单（交制作人分派）

### BUG-T013-01（P1 · 阻塞 V1.0 出口标准）：网页包 `index.pck` 达 106.71 MiB，超 70 MB 红线 +52.4%
- **现象**：线上 Web 版（`59b40a5`）`index.pck` 实测 **106.71 MiB（111.89 MB）**，`export/web` 整包未压缩 **148.73 MiB**（gzip **113.59 MiB**），远超 `plan_v1.0.md` D3「≤ 70 MB」标准。
- **根因**：后期新增的 34 张 JPG 与 701 张 PNG 均保留了 Godot 默认 `compress/mode=0`（无损），仅 34 张 JPG 就反向膨胀了 +18.55 MiB（`ui/talent_bg` 高达 4.58×）；另 6 首 BGM 为 128~160 kbps。
- **建议分派**：程铁手（批量更新 `.import` 预设为 `compress/mode=1` 有损 WebP 并重导；可选把 6 首高码率 BGM 统一转 96 kbps OGG）。

### BUG-T013-02（P1 · 回归测试门禁失效）：`tests/sim_test.gd` 默认全套运行漏跑 8 个新增回归测试函数
- **位置**：`tests/sim_test.gd` L120–134。
- **现象**：`_gear_ui_test`（`gearui`）、`_legendary_test`（`legend`）、`_edition_test`（`edition`）、`_huashan_test`（`huashan`）、`_yanmen_reinf_test` / `_yanmen_true_dmg_test` / `_yanmen_ally_leash_test` / `_yanmen_guide_test`（`yanmen`）写成 `if only == "...":`，缺少 `only == "" or`。导致 CI（`pages.yml`）与 `tools/run_all_tests.sh` 运行默认全套测试时，这 5 组 8 个函数**从未执行**。
- **风险**：装备界面改版、20 件传说武器词条、DLC 开关、第 6 关华山之巅、雁门友军牵绳在 `59b40a5` 上实际处于「未验证」状态。
- **建议分派**：
  1. 制作人先在云端 Godot 对 `59b40a5` 立即补跑以下 5 条命令确认现状：
     ```bash
     for k in gearui legend edition huashan yanmen; do
       TEST_ONLY=$k godot --headless --path . res://tests/sim_test.tscn || echo "FAIL: $k"
     done
     ```
  2. 确认无失败后，派程铁手或测试将 L120–134 这 5 组条件改为 `if only == "" or only == "...":` 并合入 `main`。

### BUG-T013-03（P2 · 导出配置泄露）：Web 包打入了 `backend/*.json` 与未接入样板图 `zone_art_samples/`
- **位置**：`export_presets.cfg` L11（`[preset.0]` Web 的 `exclude_filter`）；`assets/maps/black_wind/zone_art_samples/`。
- **现象**：
  1. `[preset.0]`（Web）的 `exclude_filter` 缺少 `backend/*`（而 `[preset.1]` Windows 和 `[preset.2]` Linux 均已排除 `backend/*`），导致 `backend/appsscript.json`、`backend/test/enh_vectors.json`、`meta_vectors.json`、`score_vectors.json` 泄露进线上 `index.pck`。
  2. T003 合入的 `assets/maps/black_wind/zone_art_samples/`（3 张未接入样板图，且缺 `.import` 文件）未被排除，CI 自动导入为 3 个 `.ctex`（262.7 KiB）一并打进了 `index.pck`。
- **建议分派**：程铁手（`export_presets.cfg` `[preset.0]` 补 `backend/*, assets/maps/*/zone_art_samples/*`）。

### BUG-T013-04（P2 · CI 门禁与并发缺陷）：`pages.yml` 缺体积门禁，且双分支推送互杀取消构建
- **位置**：`.github/workflows/pages.yml` L9、L17–19、L84–91。
- **现象**：
  1. `main` 与 `claude/confident-dirac-vholjn` 共用 `concurrency: group: pages, cancel-in-progress: true`，每次合并同步推送都会互杀：先后造成 `8c791c1`（`main` Run `46422502780` 被取消）及 `7a6cf8f` / `e252ceb` / `42b2d75` / `59b40a5`（`claude/confident-dirac-vholjn` Run `46498939925` 等连续 4 次被取消）。
  2. `build` 步骤没有检查 `export/web/index.pck` 体积，导致体积从 ~54 MB 涨到 106.71 MiB 全程无告警。
- **建议分派**：程铁手（在 `build` 步骤打印 `export/web` 文件大小并加 `index.pck <= 70 MB` 校验；区分非 `main` 分支部署或取消双分支同时触发 `pages`）。

### BUG-T013-05（P3 · 审计工具过时，已并入 T016）：`tools/audit_audio.py` 备注与实际打包配置及报告模板不一致
- **位置**：`tools/audit_audio.py` L24、L126–139。
- **现象**：
  1. L24 将 `guangming.ogg` 标为 `OK` 并备注「打包加密 .pck」，但 `export_presets.cfg` 三个预设均为 `encrypt_pck=false`（老板已拍板换曲，待换曲后清理）。
  2. `--write-report` 模板写死了「7 首 BGM」「122 个 SFX」「2 首商用风险」，与实际扫描结果（10 首 BGM、123 个 SFX）脱节。
- **建议分派**：程铁手已在 T016 中承接模板改造，顺带核对 L24 备注与加密配置一致性即可。
