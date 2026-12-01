# 群侠千招

> 英文参考名：Heroes of Thousand Arts

Godot 4.4 · 武侠题材 Survivor-like · 独立开发 · 网页版（朋友间非商业试玩）

## 🎮 开始游戏

**👉 [点这里直接玩（网页版）](https://taykokjun-88.github.io/wuxia-survivor/)**

<https://taykokjun-88.github.io/wuxia-survivor/>

电脑浏览器打开即可，不用安装；需要**邀请码**注册账号（向作者索取）。每个账号最多 **5 个角色**，四个流派：**武者 / 剑侠 / 刀客 / 杨家将**。

> 招式、角色均为**原创命名**，不使用任何受版权保护的作品名称。美术由 AI 绘图工具制作，音乐为 CC BY 4.0 授权曲目，音效以 AI 生成为主，游戏内部分文字由 AI 参与撰写（署名见 [`docs/credits.md`](docs/credits.md)）。

## 玩法概览

- **流派**：
  - **武者**（拳掌）：内力深厚，靠**盈境**（内力高）增伤；**蓄劲**——每次出手攒劲，满 100 打出「寸劲震爆」；真气爆发 = 「**拳掌无敌**」6 秒（天赋可延长；无敌、每下出手触发寸劲、20% 真伤，期间内力不恢复）。
  - **剑侠**：吃速度 / 攻速 / 敏捷。剑侠角色通关任意一关后经剧情领悟，起手可选**无迹九变剑**——整局只有这一招，靠「九变」强化：总层数 9 破兵微步、18 万法皆破、27 真·无迹九变剑。
  - **刀客**：吃气血；**刀魂**越多刀法越强，4 个刀法出手耗血，气血降到 20% 触发「**真·霸刀破岳**」（10 秒免耗血、回复翻倍）。
  - **杨家将**（长兵 · 枪 / 棍）：自带格挡与守势反击；移动攒**枪势**（触发游龙突与枪影追击），近身命中 / 格挡攒**棍势**；局内有概率领悟隐藏武功「无名枪法」。
- **版本划分**：剑侠、无迹九变剑和「奥义」属于计划中的 DLC 1。网页版是 `edition = "dev"`，全部内容开放（见 `scripts/entitlements.gd`）。

### 六个关卡

| 关卡 | 大 Boss 现身 | 进入条件 | 适合局外等级 | 推荐装备分 |
|---|---|---|---|---|
| 1. 黑风寨 | 10:00 | — | Lv1~15 | — |
| 2. 赤焰巅 | 13:00 | 局外 Lv5 | Lv10~25 | 40 |
| 3. 海棠屿·八卦迷阵 | 14:00 | 通关赤焰巅、Lv20 | Lv22~32 | 70 |
| 4. 少林古刹·十八金银铜阵 | 15:00 | 通关海棠屿、Lv28 | Lv30~42 | 100 |
| 5. 北疆雁门关 | 8:00（单挑后进二阶段，友军驰援） | 通关少林古刹、Lv36 | Lv36~50 | 130 |
| 6. 华山之巅 | 无杂兵，连战四位宗师后四人齐上 | 通关雁门关、Lv40 | Lv40~50 | 150 |

- 第 1~5 关有疆界和固定布局；海棠屿地面八卦阵周期生成 / 重排，在阵内待满 8 秒触发「唯我破阵」。第 6 关开局 10 级，每胜一位宗师再升 10 级。
- 升级时三选一（新招式 / 新心法 / 强化已有项目），**每次强化有品质**（白 / 蓝 / 紫 / 金，50% / 25% / 18% / 7%）。**另觅机缘**：局外每满 5 级，局内多 3 次重抽升级卡。
- 局内还有江湖奇遇、过场剧情、药葫芦（按 Q）。
- **局外成长（按角色）**：修为 → 局外等级（满级 50）；属性点（每级 3 点）；**天赋树**（刚 / 柔 / 灵三系页签，总容量 150 点，每级 2 点，满级最多投 99 点后出现各职业专属的第 100 点「极意」）；**装备**（武器 / 上衣 / 下半身 / 鞋子 / 配饰，4 档稀有度，传说武器有独门词条）；**铁匠**强化与洗练。
- **小镇「竹溪村」**：WASD 走动，靠近 NPC 按 E——驿卒（出发 / 选地图）、武馆师父（属性、天赋、轻功研习、木人桩与试炼）、王铁匠（装备，首次在黑风寨救出后开放）、药师（出征丹 / 药葫芦 / 炼丹炉）、掌柜（排行榜 / 反馈 / 切换角色 / 退出登录）、茶馆老包（图鉴与密卷）、老村长（主线）。
- **排行榜**：总分 / 最快通关 / 最高等级，**按地图、按角色**；可只看本群。

| 操作 | 按键 |
|---|---|
| 移动（自动攻击） | WASD / 方向键 |
| 轻功（冲刺 / 瞬移，耗内力） | 空格 / Shift |
| 真气爆发 | E |
| 药葫芦 | Q |
| 角色面板 | C |
| 升级 / 秘籍选择 | 1 / 2 / 3 或鼠标点击；**R = 另觅机缘** |
| 收起 / 展开 HUD | Tab |
| 暂停 | Esc |
| 全屏 | F11 / Alt+Enter |

支持触屏（iPad / 手机）和手柄。

## 在线玩（网页版）

目标平台是 Steam 桌面版；网页版是作者自己的游玩 / 测试接口，发链接即可玩，不需要安装。

- 构建：`tools/build_web.sh`（需要 Godot 4.4.1 + Web 导出模板），产物在 `export/web/`。
- 本地预览：`cd export/web && python3 -m http.server 8000`，打开 <http://localhost:8000>。
- 发布：`.github/workflows/pages.yml`，推送到 `main` 后先跑测试，再自动构建并发布到 GitHub Pages。
- 体积：2026-12-01 压缩前实测 `index.pck` 约 107 MiB、`index.wasm` 约 42 MiB（gzip 后约 9 MiB）；大图改有损压缩后 `index.pck` 估算约 69 MiB，实际大小看每次构建的「网页包大小」记录。接入新美术后跑一次 `python3 tools/lossy_textures.py`（Godot 默认按无损导入）。
- 单线程导出（`variant/thread_support=false`），不需要 COOP/COEP 响应头，普通静态托管就能跑。
- 网页音频要用「流式」播放（`audio/general/default_playback_type.web=0`），否则 OGG / 采样会没声音。

## 桌面版（Steam 准备中）

`export_presets.cfg` 里有 Windows / Linux 导出预设（`steam` 特性，离线单机，本机存档），`.github/workflows/steam_desktop.yml` 负责构建。尚未上架。

## 账号、角色与排行榜（Google 表格 + Apps Script）

网页版**没有游客模式**：必须有账号才能玩。注册需要**邀请码**（昵称 + PIN + 邀请码），后台可以设置多个邀请码，每个码就是一个「群」（可限人数、昵称名单、到期日期）。**登录后先进选人界面**：每个账号最多 5 个角色，可创建（选流派 + 起名字）/ 删除；每个角色有自己的局外等级、天赋、装备、银两和通关进度。可以在游戏里提反馈。`data/config.json` 里的 `api_url` 留空时：桌面版单机玩（单机存档同样支持 5 个角色）；**网页版会提示「在线服务还没有配置好」**。

- 后端是一张 Google 表格 + 一段 Apps Script（`backend/Code.gs`）：PIN 加盐哈希、令牌、失败锁定、邀请码、日志、反馈；表：玩家 / 角色 / 排行 / 日志 / 反馈 / 邀请。成绩、掉落、银两、强化、天赋校验都在服务器端。
- **部署步骤见 [`backend/README.md`](backend/README.md)**，更新与验收见 [`docs/deploy_checklist_v1.0.md`](docs/deploy_checklist_v1.0.md)。**每次改了 `backend/Code.gs` 都要重新部署**（部署 → 管理部署 → 新版本）。
- 排行榜得分公式：击杀数 + 等级×100 + 击败 Boss 数×1000；通关另加 5000 + (900 − 用时秒)×10（最少 0）。

## 运行（桌面编辑器）

1. 安装 [Godot 4.4+](https://godotengine.org/download)（标准版即可）。
2. 用 Godot 打开本目录的 `project.godot`，按 F5。

## 目录结构

```
data/game_data.json        数值：技能 / 心法 / 轻功 / 敌人 / 地图 / 装备 / 流派（只改表，不动代码）
data/talent_trees.json     四个职业的天赋树
scripts/data.gd            Autoload：读表、注册输入、加载字体
scripts/save.gd            Autoload：存档（多角色：流派 / 局外成长 / 天赋 / 装备）
scripts/net.gd             Autoload：账号 / 角色 / 排行榜 / 反馈（调用后端）
scripts/sfx.gd, bgm.gd     Autoload：音效（含变体轮换）/ 背景音乐
scripts/world.gd           游戏世界：模拟 + 绘制（step(dt) 与渲染无关，可无头测试）
scripts/skills/            技能基类 + 四个流派的招式行为与专属强化
scripts/boss_ai.gd         Boss 技能与阶段；enemy.gd / projectile.gd 敌人与弹体数据
scripts/talents.gd, talent_grid.gd   天赋规则 + 天赋树界面
scripts/gear.gd, meta.gd   装备 / 局外成长公式（后端有同一份，测试用共用向量校验）
scripts/entitlements.gd    版本 / DLC 持有开关
scripts/hud.gd, main.gd    HUD / 各种界面；状态机 + 输入 + 相机
scripts/town.gd, story.gd  小镇与剧情
backend/                   Google Apps Script 后端 + Node 测试 / 模拟服务器
tools/                     美术处理 / 地图布局 / 字体裁剪 / 音频审计 / 测试脚本
tests/                     无头模拟测试、平衡机器人、截图脚本、网页端到端测试
docs/                      设计稿、美术需求、进度（plan_progress_todo.md）
```

当前进度见 [`docs/plan_progress_todo.md`](docs/plan_progress_todo.md)，流派设计见 `docs/design_*.md`。

## 测试

```bash
# 一键：音频审计 + 后端（Node）+ 游戏（Godot 无头）+ 前后端天赋交叉检查
tools/run_all_tests.sh

# 网页端到端（真实网页 + 模拟后端 + Chromium，较慢，需要 playwright）
tests/e2e/run.sh

# 只跑一部分：TEST_ONLY=upgrade | cards | blade | plan6 | chars | survive | boss | dugu | matrix | full ...
TEST_ONLY=plan6 godot --headless --path . res://tests/sim_test.tscn

# 注意：下面 5 组目前不在默认全套里，要单独跑
TEST_ONLY=gearui godot --headless --path . res://tests/sim_test.tscn   # 另有 legend / edition / huashan / yanmen

# 平衡报告：多种子存活（SCHOOL=fist|sword|blade|spear）/ Boss 战耗时（MAP=guangming）
SCHOOL=blade TEST_ONLY=survive godot --headless --path . res://tests/sim_test.tscn
SCHOOL=sword MAP=guangming TEST_ONLY=boss godot --headless --path . res://tests/sim_test.tscn

# 真实渲染截图（需要显示或 xvfb）
SHOT_DIR=/tmp/shots xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/shot.tscn
```

> 测试 bot 只会基本的走位和随机选择，数值只能当粗略参考，真实手感需要人来玩。

## 字体

浏览器里没有系统字体可回退，所以**自带中文字体**：霞鹜文楷（LXGW WenKai，SIL OFL 协议，见 `assets/fonts/OFL.txt`），
已裁剪成常用字。`main.ttf` 是正文，`main_bold.ttf` 用于「极」等需要突出的字。
新增文案用到了字库里没有的生僻字时，重新运行 `python3 tools/subset_font.py`（见脚本注释）。

## 角色 sprite 流水线

AI 出的洋红底条带 → `tools/process_sprites.py` → 游戏用 sprite（透明底、统一缩放、脚底对齐）。
工具会自动处理 AI 出图的常见毛病：紫色动态模糊拖影、帧交界的细竖线、飘在外面的深色碎块（靠近角色的浅色特效如拳风、气劲弧、速度线会保留）。
游戏启动时读取各流派目录下的 `anim.json`（武者 `assets/sprites/player/`），**缺哪条动画就回退到待机**。

下面是最早一批素材的处理示例（格子尺寸与帧数以现在的 `anim.json` 为准）：

```bash
pip install pillow numpy scipy
S=assets/sprites/source
python3 tools/process_sprites.py palette $S/*.jpg --colors 32            # 用全部素材建共用调色板（加新素材后要重建并重跑全部动画）
python3 tools/process_sprites.py strip $S/idle.jpg  idle  --frames 4 --use 1,3,4,3 --fps 4
python3 tools/process_sprites.py strip $S/walk.jpg  walk  --frames 6 --use 5,6 --ref-frame 5 --fps 6
python3 tools/process_sprites.py strip $S/punch.jpg punch --frames 4 --fps 16 --once
python3 tools/process_sprites.py strip $S/palm.jpg  palm  --frames 4 --use 1,3,4 --fps 12 --once --scale-mode image
python3 tools/process_sprites.py strip $S/dash.jpg  dash  --frames 3 --fps 14 --once --scale-mode image --align keep
python3 tools/process_sprites.py strip $S/ult.jpg   ult   --frames 4 --fps 8  --once --scale-mode image
python3 tools/process_sprites.py strip $S/death.jpg death --frames 4 --fps 6  --once --scale-mode image
python3 tools/process_sprites.py strip $S/hurt.jpg  hurt  --frames 2 --fps 10 --once --scale-mode image
```

- `--use 1,3,4,3`：只用并重排其中几帧（跳过出坏的帧）；`--ref-frame`：缩放参考帧，应选**站姿**的那一帧；
  `--scale-mode image`：没有站姿的动画按图高比例缩放；`--align keep`：保留帧间高低（冲刺腾空）。

动画名：`idle walk dash hurt death punch palm ult`。游戏自动选择：静止 idle、移动 walk、冲刺 dash、受击 hurt、
阵亡 death；连山贯日拳 / 裂脉震拳 / 沉岳铁拳出招播放 punch，其余武者技能播放 palm，真气爆发播放 ult。

## 美术与音频素材

- 立绘 / 封面 / 结算图 / 小镇 / 地图 / 敌人 / 图标 / 特效：AI 绘图工具制作后用 `tools/process_*.py` 处理（去洋红底、切帧、统一缩放）。绘图需求文档在 `docs/redraw/`，待画清单见 `docs/redraw/redraw_todo_overview.md`。
- **天赋树**每个系的背景与节点牌匾：`assets/ui/talent_bg/`、`assets/ui/skin/<流派>/`；节点图标 `assets/icons/talents/`；**选人界面**角色全身像：`assets/char_select/<流派>.png`。
- **音效**：116 个 AI 生成音效（Google Gemini）+ Kenney CC0 + 1 个程序合成，`tools/audit_audio.py` 审计。**背景音乐** 10 首，按场景切换（登录 / 小镇 / 六个关卡 / 小 Boss / 大 Boss），暂停菜单可分别开关音乐和音效。来源与署名见 [`docs/credits.md`](docs/credits.md)，审计见 [`docs/audio_audit_report.md`](docs/audio_audit_report.md)。

## 路线图

| 里程碑 | 状态 |
|---|---|
| 四个流派、10 个心法、7 个轻功、升级品质与强化、另觅机缘 | ✅ |
| 账号 / 多角色 / 邀请码 / 排行榜（按地图、按角色）/ 反馈 | ✅ |
| 局外成长：等级 / 属性点 / 天赋树（150 点容量 + 极意）/ 装备 / 铁匠 / 药铺 | ✅ |
| 小镇、选人界面、网页导出、中文字体、音乐与音效、桌面导出预设 | ✅ |
| 第 1~6 关内容接入 | ✅（分区美术、第 6 关动作与特效、实机验收未完） |
| V1.0 出口：平衡 / 美术 / 音频 / 技术 / 文档（见 [`docs/plan_v1.0.md`](docs/plan_v1.0.md)） | 进行中 |
| Steam 上架、DLC | 待做 |
