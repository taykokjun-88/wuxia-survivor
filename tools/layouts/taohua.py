"""第 3 关 海棠屿·八卦迷阵 —— 海上孤岛。设计意图：
  · 岛约 5000×4300，四周是海（出不去）；正中是直径 1720 的八卦阵广场（地面八门轮换），出生点在阵眼；
  · 广场外圈立八根石柱标出八个方位；
  · 北面是海棠亭（千机仙子的居所，亭前石桌、古琴），西面是翠竹迷阵（蛇形竹径），东面是同心圆的桃林，
    南面是药圃与石山，东南是演武场（箭靶 / 旗座）；
  · 四个码头（南 / 北 / 东 / 西）是刷怪入口。
"""
import sys, pathlib, math
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from lib import Layout, blob

POLY = blob(0, 0, 2400, 2050, bumps=((3, 0.07, 0.4), (5, 0.04, 1.3), (7, 0.025, 2.1), (2, 0.04, 0.9)))
L = Layout("海棠屿", POLY, start=(0, 0), outside={"color": "#173646", "edge": "#d6c08a", "edge_w": 24}, base_tile=0)
L.block_default = {"peach_tree": True, "taihu_rock": True, "bamboo": True, "stone_pillar": True, "rockery": True, "pavilion": True, "railing": True, "flag_base": True}
L.d["anchors"] = {"bagua": [0, 0]}

# 地貌：0 草地  1 带土的草  2 卵石  3 粉砖
L.zone(3, circle=[0, 0, 880])                                                     # 八卦阵广场
L.zone(1, ellipse=[-1500, -300, 560, 520])                                        # 竹林地
L.zone(1, ellipse=[1500, 250, 620, 620])                                          # 桃林地
L.zone(1, ellipse=[0, 1450, 1100, 380])                                           # 药圃
L.zone(3, ellipse=[0, -1300, 520, 330])                                           # 海棠亭台
L.zone(2, ellipse=[1500, 1100, 480, 300])                                         # 演武场
for end in ((0, 1900), (0, -1850), (-2250, 0), (2250, 0)):                         # 四条卵石路：码头 → 广场
    L.road(2, [end, (end[0] * 0.47, end[1] * 0.47)], 150)

# 广场：八根方位石柱（两柱之间是 ~600 的豁口）、八盏石灯、四处落花
for k in range(8):
    a = math.radians(22.5 + 45 * k)
    L.prop("stone_pillar", math.cos(a) * 900, math.sin(a) * 900)
    b = math.radians(45 * k)
    L.prop("stone_lantern", math.cos(b) * 700, math.sin(b) * 700, block=False)
for a in (45, 135, 225, 315):
    L.prop("petal_pile", math.cos(math.radians(a)) * 330, math.sin(math.radians(a)) * 330)

# 北：海棠亭 + 石桌古琴；半圈栏杆，南向留口
L.prop("pavilion", 0, -1380)
L.prop("stone_table", -260, -1230); L.prop("guqin", -260, -1250, block=False); L.prop("stone_table", 260, -1230); L.prop("flute_stand", 270, -1250, block=False)
L.ring("railing", (0, -1330), 460, 13, a0=190, a1=350, ry=270)
L.prop("stone_lantern", -560, -1060, block=False); L.prop("stone_lantern", 560, -1060, block=False)
L.cluster(["petal_pile"], (0, -1100), 160, 4, block=False)

# 西：翠竹迷阵——五排竹子交错留口，走成蛇形
for i, y in enumerate((-640, -480, -320, -160, 0)):
    L.line("bamboo", (-2000, y), (-1050, y), 95, gaps=[(0, 260)] if i % 2 == 0 else [(680, 950)])
L.prop("taihu_rock", -1500, -780); L.prop("taihu_rock", -1180, 200)
L.prop("stone_table", -1500, 430, block=False); L.prop("stone_lantern", -1700, 420, block=False)

# 东：桃林——三圈同心的桃树，圈上留口且口的方位逐圈错开
for r, n, gap in ((300, 9, (200, 260)), (470, 14, (20, 80)), (640, 19, (110, 170))):
    for i in range(n):
        a = 360 * i / n
        if gap[0] <= a <= gap[1]:
            continue
        L.prop("peach_tree", 1500 + math.cos(math.radians(a)) * r, 250 + math.sin(math.radians(a)) * r)
L.prop("petal_pile", 1500, 250, block=False); L.prop("stone_table", 1500, 215, block=False)
L.cluster(["petal_pile"], (1500, 250), 520, 8, block=False)

# 南：药圃（可穿行的低矮药畦）+ 一对太湖石、假山
for x in (-760, -540, -320, 320, 540, 760):
    L.prop("herb_bed", x, 1380, block=False); L.prop("herb_bed", x, 1500, block=False)
for x in (-640, 640):
    L.prop("basket", x, 1260, block=False)
L.prop("taihu_rock", -980, 1600); L.prop("taihu_rock", 980, 1600); L.prop("rockery", -1500, 1250); L.prop("rockery", 1750, 1450)
L.prop("rockery", 0, 1750)

# 东南：演武场——一排箭靶、三座旗座
for i in range(5):
    L.prop("target", 1250 + i * 170, 1020, block=False)
for x in (1330, 1500, 1670):
    L.prop("flag_base", x, 1230)

# 海岸：桃树成带（装饰为主），岸边零星太湖石
L.along_edge("peach_tree", 130, 240, every_block=2)
L.along_edge("taihu_rock", 60, 700, block=True)

L.gate("南码头", 0, 1900); L.gate("北码头", 0, -1850); L.gate("东码头", 2250, 0); L.gate("西码头", -2250, 0)
L.gate("东南滩", 1700, 1450); L.gate("西北滩", -1700, -1400)
L.d["gate_ratio"] = 0.4
L.save("taohua")
