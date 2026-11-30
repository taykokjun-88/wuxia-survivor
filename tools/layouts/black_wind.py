"""第 1 关 黑风寨 —— 山贼盘踞的山寨。设计意图：
  · 地图约 4700×4100：南面是寨门（玩家进寨的来路），北面是聚义堂（山大王所在），中间是校场。
  · 校场（出生点）开阔，留足绕圈空间；两侧是营地（帐篷 / 篝火，挡路但留巷道）；
  · 校场与聚义堂之间有一道内墙，只留正中一个口子——后期 Boss 战的卡位点；
  · 寨门内有拒马（尖桩）收窄成瓶颈；东西两侧各有一条山间小路（出入口）；
  · 四周是林带 + 峭壁，走不出去。
"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from lib import Layout

POLY = [(-2150, -1450), (-1400, -1600), (-520, -1620), (-480, -2050), (480, -2050), (520, -1620), (1400, -1600), (2150, -1450),
        (2350, -600), (2300, 500), (2200, 1300), (1500, 1650), (520, 1700), (480, 2050), (-480, 2050), (-520, 1700),
        (-1500, 1650), (-2200, 1300), (-2300, 500), (-2350, -600)]

L = Layout("黑风寨", POLY, start=(0, 250), outside={"color": "#12100c", "edge": "#6b5230", "edge_w": 16}, base_tile=1)
L.scale = {"tree": 1.8, "rock": 1.7, "tent": 2.1, "banner": 1.7, "barrel": 1.6, "campfire": 1.6, "spikes": 1.7, "bones": 1.4}
L.block_default = {"tent": True, "rock": True, "barrel": True, "spikes": True, "banner": True}

# ---- 地貌（0 泥地 1 枯草 2 灰烬 3 石板）----
L.zone(0, ellipse=[0, 150, 1000, 760])                               # 校场：夯土
L.zone(0, ellipse=[-1500, -350, 560, 520])                           # 西营地
L.zone(2, ellipse=[1500, -350, 540, 500])                            # 东营地：被火烧过
L.zone(2, ellipse=[-1480, 900, 330, 260])                            # 西南：废弃的火堆场
L.zone(3, rect=[-480, -2050, 960, 480])                              # 聚义堂前的石板台
L.road(3, [(0, 2050), (0, 1100), (0, -1000), (0, -1650)], 170)      # 寨门 → 聚义堂的石板大路
L.zone(0, ellipse=[0, 1500, 600, 280])                               # 寨门内的空地

# ---- 边界：林带（外圈只作装饰，内圈每 3 棵挡一棵，形成不规则的天然屏障）----
L.along_edge("tree", 70, 120, block=False)
L.along_edge("tree", 230, 210, every_block=3)
L.along_edge("rock", 40, 520, block=True)                           # 崖边巨石

# ---- 内墙：把校场与聚义堂隔开，正中留 520 宽的口子（沿路）----
for x0, x1 in ((-1500, -260), (260, 1500)):
    L.wall((x0, -1270, x1 - x0, 44))
    L.line("spikes", (x0, -1250), (x1, -1250), 105, block=False)
L.wall((-1560, -1330, 60, 160)); L.wall((1500, -1330, 60, 160))      # 墙头两端的粗壮立柱
L.prop("banner", -300, -1262); L.prop("banner", 300, -1262)          # 墙口两侧的大旗
L.prop("banner", -560, -1262, block=False); L.prop("banner", 560, -1262, block=False)

# ---- 寨门：两侧拒马，中间是 360 宽的瓶颈 ----
L.line("spikes", (-740, 1630), (-190, 1650), 95)
L.line("spikes", (190, 1650), (740, 1630), 95)
L.line("spikes", (-740, 1630), (-700, 1330), 95)
L.line("spikes", (740, 1630), (700, 1330), 95)
L.prop("banner", -200, 1990); L.prop("banner", 200, 1990)
L.prop("barrel", -330, 1800); L.prop("barrel", -380, 1760); L.prop("barrel", 340, 1790)
L.prop("campfire", -440, 1520, block=False); L.prop("campfire", 440, 1520, block=False)
L.cluster(["bones"], (0, 1950), 200, 4, block=False)

# ---- 西营地：两排帐篷，中间一条 260 宽的巷道，篝火 + 酒桶 ----
for y in (-700, -250, 200):
    L.prop("tent", -1750, y); L.prop("tent", -1250, y)
L.prop("campfire", -1500, -480, block=False); L.prop("campfire", -1500, -30, block=False)
L.prop("barrel", -1640, -480); L.prop("barrel", -1590, -440); L.prop("barrel", -1380, -40)
L.prop("banner", -1500, -900)
L.cluster(["bones", "barrel"], (-1500, 480), 160, 5)

# ---- 东营地：被焚毁的营地，歪倒的帐篷、残骸 ----
for (x, y) in ((1300, -650), (1750, -500), (1350, -100), (1800, 50), (1450, 380)):
    L.prop("tent", x, y)
L.prop("campfire", 1560, -280, block=False)
L.cluster(["bones"], (1560, -300), 330, 8, block=False)
L.cluster(["barrel"], (1700, -750), 90, 3)
L.prop("banner", 1500, -900)

# ---- 校场四周：石堆形成的绕圈障碍（出生点 600 以内不放）----
for (cx, cy) in ((-880, 880), (880, 880), (-980, -560), (980, -560)):
    L.prop("rock", cx - 70, cy); L.prop("rock", cx + 60, cy - 40); L.prop("rock", cx + 10, cy + 70)
L.prop("campfire", -420, 460, block=False); L.prop("campfire", 420, 460, block=False)
L.prop("banner", -640, 150); L.prop("banner", 640, 150)
L.ring("bones", (0, 250), 760, 8, block=False, ry=560)               # 校场外圈散落的骨殖（装饰）

# ---- 聚义堂：石板台两侧立旗、篝火、酒桶，中间留给 Boss ----
L.line("banner", (-420, -1900), (-420, -1700), 100, block=False)
L.line("banner", (420, -1900), (420, -1700), 100, block=False)
L.prop("campfire", -300, -1850, block=False); L.prop("campfire", 300, -1850, block=False)
L.cluster(["barrel"], (-380, -2000), 60, 3); L.cluster(["barrel"], (380, -2000), 60, 3)

# ---- 出入口 ----
L.gate("寨门", 0, 1960)
L.gate("西山径", -2230, 250)
L.gate("东山径", 2230, 250)
L.gate("后堂", 0, -1990)
L.d["gate_ratio"] = 0.35

L.save("black_wind")
