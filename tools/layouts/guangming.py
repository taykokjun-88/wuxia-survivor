"""第 2 关 赤焰巅（赤焰宗总坛）—— 中原五派围攻魔教总坛。设计意图：
  · 山顶台地约 4800×4400，中央是一座有围墙的总坛；围墙外还有一圈 600 宽的外环道，可以绕着总坛跑；
  · 总坛四面各有一个门洞：南山门最宽（狮子门 + 拒马，五派联军的营地在门外），东西侧门 360，北面通后殿；
  · 坛内：中央火坛广场（出生点）→ 北面后殿石台（Boss 战场）；四角是残垣断柱，绕圈用；
  · 外环道的四个转角是五派营地 / 崖边松林。
"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from lib import Layout

POLY = [(-2000, -2200), (2000, -2200), (2400, -1800), (2400, 1600), (2000, 2000), (-2000, 2000), (-2400, 1600), (-2400, -1800)]
L = Layout("赤焰巅", POLY, start=(0, 380), outside={"color": "#14100f", "edge": "#7a3a22", "edge_w": 18}, base_tile=2)
L.block_default = {"gm_wall_h": True, "gm_wall_v": True, "gm_wall_corner": True, "column_fallen": True, "pillar_broken": True,
                   "rock_pile": True, "gm_chevaux_h": True, "cauldron": True, "lion_gate": True}

# 地貌：0 米白石板  1 灰砖  2 砾石  3 青灰石板
L.zone(1, rect=[-1500, -1500, 3000, 2600])                    # 坛内灰砖地
L.zone(3, ellipse=[0, -100, 680, 600])                        # 火坛广场
L.zone(0, rect=[-820, -1500, 1640, 560])                      # 后殿石台
L.road(0, [(0, 2000), (0, 1100), (0, 500)], 240)              # 南山门到广场的大道
L.zone(0, ellipse=[0, 1500, 640, 300])                        # 山门外的集结场

# 围墙（横竖两套图分开摆，首尾相接，留门洞）：左右 x=±1500，上下 y=-1500 / 1100
# 尺寸和碰撞块在 assets/maps/guangming/props/meta.json：横段宽 128，碰撞整宽；竖段高 128、间距 126，碰撞整段高
for y in (1100, -1500):                                       # 南墙 / 北墙：门洞 x = ±201（山门 / 后门）
    for k in range(10):
        x = 265 + 128 * k                                     # 最外一段到 1481，和转角（±1500，半宽 40）搭上
        L.prop("gm_wall_h", -x, y)
        L.prop("gm_wall_h", x, y)
for x in (-1500, 1500):                                       # 西墙 / 东墙：侧门 y = -237 ~ 210
    for k in range(10):
        L.prop("gm_wall_v", x, -239 - 126 * k)                # 门以北：-1373 ~ -239
    for k in range(7):
        L.prop("gm_wall_v", x, 336 + 126 * k)                 # 门以南：336 ~ 1092
for cx, cy in ((-1500, -1500), (1500, -1500), (-1500, 1100), (1500, 1100)):
    L.prop("gm_wall_corner", cx, cy)
L.prop("lion_gate", -250, 1100); L.prop("lion_gate", 250, 1100)                    # 山门石狮
L.prop("lantern", -330, 1130, block=False); L.prop("lantern", 330, 1130, block=False)

# 门外：五派联军的营地（南面）——拒马分出一条冲锋道
L.line("gm_chevaux_h", (-772, 1450), (-308, 1450), 116)             # 一段宽 116，五段首尾相接
L.line("gm_chevaux_h", (308, 1450), (772, 1450), 116)
for x in (-1200, -900, 900, 1200):
    L.prop("war_banner", x, 1380)
for (x, y) in ((-1500, 1650), (-1250, 1700), (1250, 1700), (1500, 1650)):
    L.prop("weapon_rack", x, y, block=False); L.prop("crate", x + 90, y + 20, block=False)
L.prop("cauldron", -1100, 1750); L.prop("cauldron", 1100, 1750)
L.prop("brazier", -560, 1700, block=False); L.prop("brazier", 560, 1700, block=False)

# 坛内·火坛广场：八座火盆围成一圈，正中香炉
L.ring("brazier", (0, -100), 540, 8, block=False, ry=470)
L.prop("censer", 0, -100, block=False)
L.prop("lantern", -330, 760, block=False); L.prop("lantern", 330, 760, block=False)
L.prop("war_banner", -620, 640, block=False); L.prop("war_banner", 620, 640, block=False)

# 坛内·四角废墟：断柱 / 倒塌的石柱 / 碎石堆，绕圈用（出生点 600 以内不放）
for sx in (-1, 1):
    L.prop("column_fallen", sx * 1020, -500); L.prop("pillar_broken", sx * 1160, -380); L.prop("pillar_broken", sx * 880, -650)
    L.prop("column_fallen", sx * 1060, 560); L.prop("pillar_broken", sx * 1200, 420)
    for k, (dx, dy) in enumerate(((0, 0), (90, -50), (-60, 70))):
        L.prop("rock_pile", sx * 1250 + dx, -1230 + dy); L.prop("rock_pile", sx * 1250 + dx, 880 + dy)
    L.prop("cauldron", sx * 760, 60)
    L.prop("weapon_rack", sx * 1300, 100, block=False); L.prop("crate", sx * 1380, 150, block=False)

# 后殿石台：两碑、四火盆、两侧断柱，中间留给 Boss
L.prop("stele", -560, -1250, block=True); L.prop("stele", 560, -1250, block=True)
for x in (-380, 380):
    L.prop("brazier", x, -1330, block=False); L.prop("brazier", x, -1050, block=False)
L.prop("pillar_broken", -720, -1180); L.prop("pillar_broken", 720, -1180); L.prop("pillar_broken", -720, -1380); L.prop("pillar_broken", 720, -1380)
L.prop("lantern", -140, -1440, block=False); L.prop("lantern", 140, -1440, block=False)
L.prop("lion_gate", -250, -1500); L.prop("lion_gate", 250, -1500)

# 外环道：崖边松林（装饰）+ 崖边碎石（挡路）+ 北侧营地
L.along_edge("pine", 90, 160, block=False)
L.along_edge("rock_pile", 170, 700, block=True)
for (x, y) in ((-1950, -1650), (1950, -1650)):
    L.prop("war_banner", x, y, block=False); L.prop("crate", x + 80, y + 70, block=False); L.prop("weapon_rack", x - 80, y + 90, block=False)
for (x, y) in ((-1950, 1100), (1950, 1100), (-1950, -500), (1950, -500)):
    L.prop("pine", x, y, block=False); L.prop("rock_pile", x + 90, y + 160)
for x in (-1900, -1700, 1700, 1900):
    L.prop("pine", x, 0, block=False)

L.gate("南山门", 0, 1950); L.gate("西南营", -2050, 1700); L.gate("东南营", 2050, 1700)
L.gate("西北崖", -2050, -1850); L.gate("东北崖", 2050, -1850); L.gate("北坡", 0, -2150)
L.gate("西坡", -2350, 0); L.gate("东坡", 2350, 0)
L.d["gate_ratio"] = 0.4
L.save("guangming")
