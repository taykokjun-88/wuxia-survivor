"""地图布局的作图工具：用「线 / 环 / 簇 / 围栏」这些有设计意图的原语摆放物件，输出 data/layouts/<id>.json 和预览 PNG。
物件摆放是固定的（同一个种子永远同一结果），不是游戏里随机撒；想改布局就改 tools/layouts/<id>.py 再重新生成。"""
import json, math, pathlib, random
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[2]


class Layout:
    def __init__(self, name, poly, start=(0, 0), outside=None, base_tile=0):
        self.d = {"name": name, "bounds": {"poly": [list(p) for p in poly]}, "start": list(start),
                  "base_tile": base_tile, "outside": outside or {}, "zones": [], "props": [], "colliders": [], "gates": [], "gate_ratio": 0.0}
        self.poly = poly
        self.rng = random.Random(7)
        self.scale = {}                     # 物件 id -> 默认缩放（临时美术偏小时统一放大）
        self.block_default = {}             # 物件 id -> 默认是否挡路

    # ---- 地貌 ----
    def zone(self, tile, **shape):
        self.d["zones"].append(dict(tile=tile, **shape))

    def road(self, tile, pts, w):
        self.d["zones"].append({"tile": tile, "path": [list(p) for p in pts], "w": w})

    # ---- 物件 ----
    def prop(self, pid, x, y, block=None, s=None):
        it = {"id": pid, "x": round(x), "y": round(y)}
        b = self.block_default.get(pid, False) if block is None else block
        if b:
            it["block"] = True
        sc = self.scale.get(pid, 1.0) if s is None else s
        if abs(sc - 1.0) > 1e-6:
            it["s"] = sc
        self.d["props"].append(it)

    def line(self, pid, p0, p1, step, block=None, s=None, wobble=0.0, skip=(), gaps=()):
        """gaps=[(d0,d1)]：沿线距起点 d0~d1 像素的一段留空（门洞）。"""
        L = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
        n = max(1, int(L / step))
        for i in range(n + 1):
            if i in skip:
                continue
            t = i / n
            if any(g0 <= t * L <= g1 for g0, g1 in gaps):
                continue
            x = p0[0] + (p1[0] - p0[0]) * t + math.sin(i * 1.7) * wobble
            y = p0[1] + (p1[1] - p0[1]) * t + math.cos(i * 2.3) * wobble
            self.prop(pid, x, y, block, s)

    def ring(self, pid, c, r, n, a0=0.0, a1=360.0, block=None, s=None, ry=None):
        ry = ry or r
        for i in range(n):
            a = math.radians(a0 + (a1 - a0) * i / max(1, n - (0 if a1 - a0 >= 360 else 1)))
            self.prop(pid, c[0] + math.cos(a) * r, c[1] + math.sin(a) * ry, block, s)

    def cluster(self, pid_list, c, rad, n, block=None):
        for i in range(n):
            a = self.rng.random() * math.tau
            r = math.sqrt(self.rng.random()) * rad
            self.prop(self.rng.choice(pid_list), c[0] + math.cos(a) * r, c[1] + math.sin(a) * r, block)

    def along_edge(self, pid, inset, step, block=None, s=None, every_block=0):
        """沿边界内侧 inset 处摆一圈（林带 / 崖边石）。every_block=k：每 k 个挡路一个。"""
        pts = self.poly
        k = 0
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            L = math.hypot(b[0] - a[0], b[1] - a[1])
            n = max(1, int(L / step))
            ex, ey = (b[0] - a[0]) / L, (b[1] - a[1]) / L
            for j in range(n):
                t = j / n
                x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                # 向内偏移（多边形按顺时针给出时，内侧是边向量右手侧的反方向——用点在多边形内的探测）
                for sgn in (1, -1):
                    nx, ny = -ey * sgn, ex * sgn
                    px, py = x + nx * inset, y + ny * inset
                    if point_in_poly((px, py), pts):
                        x, y = px, py
                        break
                x += math.sin(k * 1.3) * step * 0.25
                y += math.cos(k * 1.9) * step * 0.25
                bl = block if every_block == 0 else (k % every_block == 0)
                k += 1
                if point_in_poly((x, y), pts):
                    self.prop(pid, x, y, bl, s)

    # ---- 碰撞体 / 出入口 ----
    def wall(self, rect):
        self.d["colliders"].append({"rect": list(rect)})

    def block_circle(self, x, y, r):
        self.d["colliders"].append({"circle": [x, y, r]})

    def gate(self, name, x, y):
        self.d["gates"].append({"x": x, "y": y, "name": name})

    # ---- 输出 ----
    def save(self, mid, art_dir=None):
        out = ROOT / "data" / "layouts" / f"{mid}.json"
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(json.dumps(self.d, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
        self.preview(ROOT / "docs" / "layouts" / f"{mid}.png")
        print(f"{mid}: 物件 {len(self.d['props'])} 碰撞体 {len(self.d['colliders'])} 出入口 {len(self.d['gates'])} → {out}")

    def preview(self, path, px=0.2):
        xs = [p[0] for p in self.poly]; ys = [p[1] for p in self.poly]
        x0, y0, x1, y1 = min(xs) - 150, min(ys) - 150, max(xs) + 150, max(ys) + 150
        W, H = int((x1 - x0) * px), int((y1 - y0) * px)
        im = Image.new("RGB", (W, H), (22, 18, 14))
        dr = ImageDraw.Draw(im)
        T = lambda p: ((p[0] - x0) * px, (p[1] - y0) * px)
        dr.polygon([T(p) for p in self.poly], fill=(120, 108, 70))
        tcol = {0: (125, 100, 70), 1: (110, 118, 66), 2: (70, 62, 58), 3: (150, 148, 140)}
        for z in self.d["zones"]:
            col = tcol.get(z["tile"], (120, 120, 120))
            if "path" in z:
                dr.line([T(p) for p in z["path"]], fill=col, width=max(2, int(z["w"] * px)), joint="curve")
            elif "poly" in z:
                dr.polygon([T(p) for p in z["poly"]], fill=col)
            elif "rect" in z:
                r = z["rect"]; dr.rectangle([T((r[0], r[1])), T((r[0] + r[2], r[1] + r[3]))], fill=col)
            else:
                c = z.get("circle") or z.get("ellipse"); rx = c[2]; ry = c[3] if len(c) > 3 else c[2]
                dr.ellipse([T((c[0] - rx, c[1] - ry)), T((c[0] + rx, c[1] + ry))], fill=col)
        dr.line([T(p) for p in self.poly] + [T(self.poly[0])], fill=(200, 160, 70), width=3)
        for c in self.d["colliders"]:
            if "rect" in c:
                r = c["rect"]; dr.rectangle([T((r[0], r[1])), T((r[0] + r[2], r[1] + r[3]))], fill=(60, 30, 30))
            else:
                a = c["circle"]; dr.ellipse([T((a[0] - a[2], a[1] - a[2])), T((a[0] + a[2], a[1] + a[2]))], fill=(60, 30, 30))
        pc = {"tree": (30, 90, 30), "rock": (110, 110, 110), "tent": (180, 60, 50), "banner": (220, 40, 40), "barrel": (140, 90, 40),
              "campfire": (255, 150, 30), "bones": (230, 230, 210), "spikes": (90, 40, 40)}
        for p in self.d["props"]:
            x, y = T((p["x"], p["y"]))
            r = 3 if p.get("block") else 2
            hc = (hash(p["id"]) * 2654435761) & 0xFFFFFF
            dr.ellipse([x - r, y - r, x + r, y + r], fill=pc.get(p["id"], ((hc >> 16) & 255 | 60, (hc >> 8) & 255 | 60, hc & 255 | 60)), outline=(255, 255, 255) if p.get("block") else None)
        for g in self.d["gates"]:
            x, y = T((g["x"], g["y"]))
            dr.ellipse([x - 7, y - 7, x + 7, y + 7], outline=(255, 255, 0), width=3)
        sx, sy = T(self.d["start"])
        dr.ellipse([sx - 6, sy - 6, sx + 6, sy + 6], fill=(255, 255, 255))
        path.parent.mkdir(parents=True, exist_ok=True)
        im.save(path)


def blob(cx, cy, rx, ry, bumps=((3, 0.10, 0.0), (5, 0.06, 1.3), (7, 0.03, 2.1)), n=72):
    """不规则椭圆（岛屿 / 山顶台地）：半径 = 1 + Σ amp·sin(k·θ + phase)。"""
    pts = []
    for i in range(n):
        t = math.tau * i / n
        r = 1 + sum(a * math.sin(k * t + ph) for k, a, ph in bumps)
        pts.append((round(cx + math.cos(t) * rx * r), round(cy + math.sin(t) * ry * r)))
    return pts


def point_in_poly(pt, poly):
    x, y = pt
    inside = False
    n = len(poly)
    for i in range(n):
        x1, y1 = poly[i]; x2, y2 = poly[(i + 1) % n]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            inside = not inside
    return inside
