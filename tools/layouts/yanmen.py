"""第 5 关 北疆雁门关 —— 一道横跨山口的关城（接入新横竖城墙/拒马/城门楼/烽火台/辽营/雪崖/雪松/新地面/界外/边缘带）。
  · 约 4400×4400，中间收窄成 2200 宽的山口，关墙横在山口上，正中是 440 宽的关门；
  · 关内（南）：出生点所在的校场，开阔；两侧有横竖石墙与转角围出后院；友军从这里驰援；
  · 关外（北）：辽军大营，拒马列阵、辽营帐篷、攻城塔、投石车、旌旗成排；
  · 关墙两端各有烽火台，关门两侧矗立城门楼；东西山坡点缀雪崖、雪松与雪堆。
"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from lib import Layout

POLY = [(-1900, -2300), (1900, -2300), (2200, -1600), (2200, -700), (1100, -250), (1100, 250), (2200, 700), (2200, 1700),
        (1700, 2100), (-1700, 2100), (-2200, 1700), (-2200, 700), (-1100, 250), (-1100, -250), (-2200, -700), (-2200, -1600)]
L = Layout(
    "北疆雁门关",
    POLY,
    start=(0, 900),
    outside={
        "color": "#0e1218",
        "tex": "res://assets/maps/yanmen/ym_void.jpg",
        "edge": "#7a8ea0",
        "edge_tex": "res://assets/maps/yanmen/ym_edge.png",
        "edge_w": 18,
    },
    base_tile=1,
)
L.scale = {"banner": 0.5}
L.block_default = {
    "ym_wall_h": True, "ym_wall_v": True, "ym_wall_corner": True,
    "ym_chevaux_h": True, "ym_gate_tower": True, "ym_beacon_tower": True,
    "ym_liao_tent": True, "ym_siege_tower": True, "ym_catapult": True,
    "ym_snow_cliff": True, "ym_snow_cliff_b": True,
}

# 地貌：0 环纹  1~3 方砖  4 ym_ground_road.jpg 新驿道
L.road(4, [(0, 2100), (0, -2300)], 280)                       # 驿道：关内到关外
L.zone(0, ellipse=[0, 1000, 620, 460])                        # 关内校场
L.zone(0, ellipse=[0, -1350, 700, 520])                       # 关外大营
L.zone(2, ellipse=[-1700, 1200, 420, 360]); L.zone(2, ellipse=[1700, 1200, 420, 360])

# 关墙（横段 ym_wall_h 宽 128 首尾相接，留正中 440 宽关门）：x∈[-1040,1040]
for k in range(6):
    x = 320 + 128 * k
    L.prop("ym_wall_h", -x, 0)
    L.prop("ym_wall_h", x, 0)
L.prop("ym_wall_corner", -1040, 0); L.prop("ym_wall_corner", 1040, 0)
L.prop("ym_beacon_tower", -1020, -90); L.prop("ym_beacon_tower", 1020, -90)   # 两端烽火台
L.prop("ym_gate_tower", -240, -30); L.prop("ym_gate_tower", 240, -30)         # 关门两侧城门楼
L.prop("banner", -360, 40, block=False); L.prop("banner", 360, 40, block=False)

# 关内：横竖石墙 + 转角围出两侧营院，拒马收出冲击道
for sx in (-1, 1):
    for k in range(6):
        L.prop("ym_wall_h", sx * (960 + 128 * k), 1480)
    L.prop("ym_wall_corner", sx * 1680, 1480)
    for k in range(3):
        L.prop("ym_wall_v", sx * 1680, 1352 - 126 * k)
    L.prop("ym_beacon_tower", sx * 1900, 1380)
L.line("ym_chevaux_h", (-560, 400), (-304, 400), 128)
L.line("ym_chevaux_h", (304, 400), (560, 400), 128)
for x in (-700, -350, 350, 700):
    L.prop("banner", x, 1580, block=False)
L.prop("ym_chevaux_h", -1500, 720); L.prop("ym_chevaux_h", 1500, 720)

# 关外：辽军大营——拒马列阵、辽营帐篷、攻城塔、投石车、成排旌旗
L.line("ym_chevaux_h", (-1664, -800), (-384, -800), 128)
L.line("ym_chevaux_h", (384, -800), (1664, -800), 128)
L.line("ym_chevaux_h", (-1472, -1500), (-704, -1500), 128)
L.line("ym_chevaux_h", (704, -1500), (1472, -1500), 128)
for sx in (-1, 1):
    L.prop("ym_liao_tent", sx * 1250, -1850)
    L.prop("ym_liao_tent", sx * 1620, -1720)
    L.prop("ym_siege_tower", sx * 760, -1160)
    L.prop("ym_catapult", sx * 1160, -1180)
    L.prop("ym_beacon_tower", sx * 1900, -1300)
for x in (-1650, -1250, -850, 850, 1250, 1650):
    L.prop("banner", x, -2050, block=False)
for x in (-400, 0, 400):
    L.prop("banner", x, -2150, block=False)

# 东西山坡：雪崖、雪松、雪堆营造北疆风雪地貌
for sx in (-1, 1):
    L.prop("ym_snow_cliff", sx * 1850, -560)
    L.prop("ym_snow_cliff_b", sx * 1880, 620)
    L.prop("ym_snow_pine", sx * 1760, -320, block=False)
    L.prop("ym_snow_pine", sx * 1780, 920, block=False)
    L.prop("ym_snow_pine", sx * 1980, -1020, block=False)
    L.prop("ym_snowdrift", sx * 1350, 320, block=False)
    L.prop("ym_snowdrift", sx * 1450, -420, block=False)
    L.prop("ym_snowdrift", sx * 520, -1750, block=False)
L.along_edge("ym_snow_pine", 120, 480, block=False)
L.along_edge("ym_snowdrift", 160, 620, block=False)

# 出入口：北面敌军来路、东西山坡、关内
L.gate("北营左", -1300, -2200); L.gate("北营中", 0, -2250); L.gate("北营右", 1300, -2200)
L.gate("西北坡", -2150, -1300); L.gate("东北坡", 2150, -1300)
L.gate("西南坡", -2100, 1400); L.gate("东南坡", 2100, 1400); L.gate("关内", 0, 2050)
L.d["gate_ratio"] = 0.5
L.save("yanmen")
