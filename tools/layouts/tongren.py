"""第 4 关 少林古刹·罗汉铜人巷 —— 十字形的寺院。设计意图：
  · 十字形：南北主巷（宽 1800、长 4600）+ 东西偏殿廊（高 1300、长 4600），中心是 1040 直径的「阵眼」庭院（出生点）；
  · 主巷两侧各立九尊石罗汉（共十八，贴着墙），形成「罗汉巷」；
  · 北面是大雄宝殿：一排红柱，正中留 520 的门；南面是山门：一对门柱 + 经幡；
  · 庭院四角各一座铜鼎（实心，绕圈用）；东西廊尽头是钟楼 / 碑林，角上是古松；
  · 四个出入口（山门 / 大殿后门 / 东西廊尽头）。
"""
import sys, pathlib, math
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from lib import Layout

POLY = [(-900, -2300), (900, -2300), (900, -650), (2300, -650), (2300, 650), (900, 650), (900, 2300), (-900, 2300),
        (-900, 650), (-2300, 650), (-2300, -650), (-900, -650)]
L = Layout("罗汉铜人巷", POLY, start=(0, 260), outside={"color": "#0d0c0b", "edge": "#6a5a3a", "edge_w": 18}, base_tile=0)
L.scale = {"bronze_ding": 0.55, "stone_luohan": 0.5, "ancient_pine": 0.5, "bell_stand": 0.5, "stone_lantern": 0.4, "sutra_banner": 0.45, "stone_stele": 0.5, "red_pillar": 0.5}
L.block_default = {"bronze_ding": True, "stone_luohan": True, "red_pillar": True, "bell_stand": True, "stone_stele": True}

# 地貌：0 深色石 1 带落叶的石板 2 暗色方砖 3 裂纹岩（阵眼）
L.road(2, [(0, -2300), (0, 2300)], 460)
L.road(2, [(-2300, 0), (2300, 0)], 460)
L.zone(3, circle=[0, 0, 520])
L.zone(1, ellipse=[-1750, 0, 420, 420]); L.zone(1, ellipse=[1750, 0, 420, 420])
L.zone(2, rect=[-900, -2300, 1800, 520])

# 主巷：十八罗汉，每侧九尊（北 5 + 南 4，贴墙）
for y in (-2100, -1800, -1500, -1200, -900):
    L.prop("stone_luohan", -790, y); L.prop("stone_luohan", 790, y)
for y in (900, 1300, 1700, 2100):
    L.prop("stone_luohan", -790, y); L.prop("stone_luohan", 790, y)
# 主巷：石灯沿大路两侧
for y in (-1650, -1050, 1050, 1650):
    L.prop("stone_lantern", -330, y, block=False); L.prop("stone_lantern", 330, y, block=False)

# 北：大雄宝殿——红柱一排，正中 520 的门；经幡、铜鼎
L.line("red_pillar", (-820, -1950), (820, -1950), 190, gaps=[(560, 1080)])
L.prop("sutra_banner", -500, -2050, block=False); L.prop("sutra_banner", 500, -2050, block=False)
L.prop("bronze_ding", 0, -2220, block=False)
L.prop("stone_stele", -620, -2230); L.prop("stone_stele", 620, -2230)

# 南：山门——一对门柱，门洞 560
L.prop("red_pillar", -340, 2080); L.prop("red_pillar", 340, 2080)
L.prop("sutra_banner", -560, 2000, block=False); L.prop("sutra_banner", 560, 2000, block=False)
L.prop("stone_lantern", -200, 2200, block=False); L.prop("stone_lantern", 200, 2200, block=False)

# 阵眼庭院：四角铜鼎（实心），中间空旷
for sx in (-1, 1):
    for sy in (-1, 1):
        L.prop("bronze_ding", sx * 430, sy * 430 + 20)
L.prop("stone_lantern", 0, -520, block=False); L.prop("stone_lantern", 0, 520, block=False)

# 东西廊：钟楼、碑林、古松
for sx in (-1, 1):
    L.prop("bell_stand", sx * 2050, 0)
    for k, x in enumerate((1250, 1560)):
        L.prop("stone_stele", sx * x, -520); L.prop("stone_stele", sx * x, 520)
    L.prop("ancient_pine", sx * 2150, -520, block=False); L.prop("ancient_pine", sx * 2150, 520, block=False)
    L.prop("ancient_pine", sx * 1100, -560, block=False); L.prop("ancient_pine", sx * 1100, 560, block=False)
    for x in (1000, 1400, 1800):
        L.prop("stone_lantern", sx * x, -240, block=False); L.prop("stone_lantern", sx * x, 240, block=False)
    L.prop("sutra_banner", sx * 1700, -300, block=False); L.prop("sutra_banner", sx * 1700, 300, block=False)

# 墙边：古松带（装饰）
L.along_edge("ancient_pine", 60, 480, block=False)

L.gate("山门", 0, 2250); L.gate("后门", 0, -2250); L.gate("东廊", 2250, 0); L.gate("西廊", -2250, 0)
L.d["gate_ratio"] = 0.35
L.save("tongren")
